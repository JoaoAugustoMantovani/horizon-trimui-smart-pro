#!/usr/bin/env python3
"""Guide and run the Horizon TrimUI build scripts on Linux or Ubuntu on WSL2."""

import os
from pathlib import Path
from queue import Empty, Queue
import shlex
import subprocess
import sys
import threading
import tkinter as tk
from tkinter import filedialog, messagebox, ttk


ROOT = Path(__file__).resolve().parent
DIST = ROOT / "dist"
RESOURCES = ROOT / "build" / "minecraft-resources"
DEPENDENCIES = (
    "sudo apt update && sudo apt install build-essential curl ca-certificates git "
    "pkg-config cmake binutils-aarch64-linux-gnu python3-tk xdg-utils xz-utils unzip zip "
    "libasound2-dev libudev-dev"
)


class PortBuilder:
    def __init__(self, window):
        self.window = window
        self.events = Queue()
        self.running = False
        self.buttons = []
        self.status = tk.StringVar(value="Ready")
        window.title("Horizon TrimUI Port Builder")
        window.geometry("840x640")
        window.minsize(590, 540)
        window.protocol("WM_DELETE_WINDOW", self.close)

        content = ttk.Frame(window, padding=20)
        content.pack(fill="both", expand=True)
        ttk.Label(content, text="Horizon TrimUI Port Builder", font=("TkDefaultFont", 19, "bold")).pack(anchor="w")
        ttk.Label(content, text="Build for TrimUI Smart Pro · Minecraft Java Edition 26.3").pack(anchor="w", pady=(2, 14))
        self.step(content, "1. Set up the build tools", "Run the dependency command in your Ubuntu terminal.",
                  "Copy install command", self.copy_dependencies)
        self.step(content, "2. Build the game", "Find the game ZIP, diagnostics ZIP and source archive in dist/.",
                  "Build and package", self.build)
        self.step(content, "3. Prepare your Minecraft resources", "Use your local Java Edition installation and a Java 25 JDK.",
                  "Choose Minecraft folder", self.resources)

        actions = ttk.Frame(content)
        actions.pack(fill="x", pady=(7, 10))
        ttk.Button(actions, text="Open porting guide", command=lambda: self.open_path(ROOT / "PORTING.md")).pack(side="left")
        ttk.Button(actions, text="Open output folder", command=self.open_output).pack(side="left", padx=6)
        ttk.Label(actions, textvariable=self.status).pack(side="right")

        log_frame = ttk.Frame(content)
        log_frame.pack(fill="both", expand=True)
        self.log = tk.Text(log_frame, wrap="word", font=("TkFixedFont", 10), height=12, state="disabled")
        scrollbar = ttk.Scrollbar(log_frame, command=self.log.yview)
        self.log.configure(yscrollcommand=scrollbar.set)
        scrollbar.pack(side="right", fill="y")
        self.log.pack(side="left", fill="both", expand=True)
        self.write("Install from dist/ using the guide. Copy prepared resources separately from build/minecraft-resources/.\n")
        window.after(100, self.drain_events)

    def step(self, parent, title, description, action, callback):
        row = ttk.Frame(parent, padding=(0, 5))
        row.pack(fill="x")
        button = ttk.Button(row, text=action, command=callback)
        button.pack(side="right", padx=(12, 0))
        self.buttons.append(button)
        ttk.Label(row, text=title, font=("TkDefaultFont", 10, "bold")).pack(anchor="w")
        ttk.Label(row, text=description, wraplength=400).pack(anchor="w")

    def copy_dependencies(self):
        self.window.clipboard_clear()
        self.window.clipboard_append(DEPENDENCIES)
        self.status.set("Install command copied")

    def open_path(self, path):
        try:
            subprocess.Popen(["xdg-open", str(path)], cwd=ROOT)
        except FileNotFoundError:
            messagebox.showinfo("Open this path", str(path), parent=self.window)

    def open_output(self):
        DIST.mkdir(exist_ok=True)
        self.open_path(DIST)

    def build(self):
        self.start([
            ["bash", "scripts/build.sh"],
            ["bash", "scripts/package.sh", "game"],
            ["bash", "scripts/package.sh", "probe"],
        ], "Build complete. See dist/.")

    def resources(self):
        folder = filedialog.askdirectory(title="Select your .minecraft or Prism Launcher folder", parent=self.window)
        if not folder:
            return
        prism = messagebox.askyesno("Launcher", "Is this the Prism Launcher folder?", parent=self.window)
        kind = "--prism-dir" if prism else "--minecraft-dir"
        self.start([["bash", "scripts/prepare-resources.sh", kind, folder, str(RESOURCES)]],
                   "Resources ready. See build/minecraft-resources/.")

    def start(self, commands, success):
        if self.running:
            return
        self.running = True
        self.status.set("Working...")
        for button in self.buttons:
            button.state(["disabled"])
        threading.Thread(target=self.run, args=(commands, success), daemon=True).start()

    def run(self, commands, success):
        try:
            for command in commands:
                self.events.put(("log", f"\n$ {shlex.join(command)}\n"))
                with subprocess.Popen(command, cwd=ROOT, stdout=subprocess.PIPE,
                                      stderr=subprocess.STDOUT, text=True, errors="replace") as process:
                    for line in process.stdout:
                        self.events.put(("log", line))
                    if process.wait():
                        self.events.put(("done", f"Stopped at {command[1]}. See output and logs/."))
                        return
        except OSError as error:
            self.events.put(("log", f"{error}\n"))
            self.events.put(("done", "Could not start the command."))
            return
        self.events.put(("done", success))

    def drain_events(self):
        output = []
        for _ in range(300):
            try:
                kind, value = self.events.get_nowait()
            except Empty:
                break
            if kind == "log":
                output.append(value)
            else:
                self.running = False
                self.status.set(value)
                for button in self.buttons:
                    button.state(["!disabled"])
        if output:
            self.write("".join(output))
        self.window.after(100, self.drain_events)

    def write(self, text):
        self.log.configure(state="normal")
        self.log.insert("end", text)
        self.log.see("end")
        self.log.configure(state="disabled")

    def close(self):
        if self.running:
            messagebox.showinfo("Build in progress", "Wait for the current step to finish before closing.",
                                parent=self.window)
        else:
            self.window.destroy()


def main():
    if not sys.platform.startswith("linux"):
        raise SystemExit("Run python3 port_builder.py inside Linux or Ubuntu on WSL2.")
    if not (os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")):
        raise SystemExit("A desktop session or WSLg is required. See PORTING.md for the terminal workflow.")
    try:
        window = tk.Tk()
    except tk.TclError as error:
        raise SystemExit(f"Cannot open the desktop display: {error}. See PORTING.md.") from error
    PortBuilder(window)
    window.mainloop()


if __name__ == "__main__":
    main()
