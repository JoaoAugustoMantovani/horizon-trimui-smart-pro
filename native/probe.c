#include <dlfcn.h>
#include <fcntl.h>
#include <glob.h>
#include <linux/input.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

typedef void *EGLHandle;
typedef unsigned EGLBoolean;
typedef void (*GLProc)(void);

static void *open_gles(void) {
    const char *path = getenv("HORIZON_PVR_GLES");
    const char *names[] = {
        "/usr/lib/libGLESv2.so.2", "/usr/lib/libGLESv2.so", "/usr/lib/libGLESv2.so.1",
        "libGLESv2.so.2", "libGLESv2.so", "libGLESv2.so.1",
    };
    const char **candidates = path && *path ? &path : names;
    size_t count = candidates == names ? sizeof names / sizeof names[0] : 1;
    for (size_t i = 0; i < count; i++) {
        void *library = dlopen(candidates[i], RTLD_NOW | RTLD_LOCAL);
        if (library) {
            printf("GLES: loaded %s\n", candidates[i]);
            return library;
        }
    }
    fprintf(stderr, "GLES: %s\n", dlerror());
    return NULL;
}

static void *gl_symbol(void *library, GLProc (*get_proc)(const char *), const char *name) {
    void *symbol = library ? dlsym(library, name) : NULL;
    if (!symbol) symbol = (void *)get_proc(name);
    if (!symbol) fprintf(stderr, "GLES: missing %s\n", name);
    return symbol;
}

enum {
    EGL_RED_SIZE = 0x3024,
    EGL_GREEN_SIZE = 0x3023,
    EGL_BLUE_SIZE = 0x3022,
    EGL_SURFACE_TYPE = 0x3033,
    EGL_WINDOW_BIT = 0x0004,
    EGL_RENDERABLE_TYPE = 0x3040,
    EGL_OPENGL_ES2_BIT = 0x0004,
    EGL_OPENGL_ES_API = 0x30a0,
    EGL_CONTEXT_CLIENT_VERSION = 0x3098,
    EGL_NONE = 0x3038,
    GL_VERSION = 0x1f02,
    GL_RENDERER = 0x1f01,
    GL_COLOR_BUFFER_BIT = 0x4000
};

static int graphics(const char *library) {
    alarm(15);
    printf("EGL: loading %s\n", library);
    void *egl = dlopen(library, RTLD_NOW | RTLD_LOCAL);
    if (!egl) {
        fprintf(stderr, "%s: %s\n", library, dlerror());
        return 1;
    }
    EGLHandle (*display_for)(void *) = dlsym(egl, "eglGetDisplay");
    EGLBoolean (*initialize)(EGLHandle, int *, int *) = dlsym(egl, "eglInitialize");
    EGLBoolean (*choose)(EGLHandle, const int *, EGLHandle *, int, int *) = dlsym(egl, "eglChooseConfig");
    EGLBoolean (*bind)(unsigned) = dlsym(egl, "eglBindAPI");
    EGLHandle (*window)(EGLHandle, EGLHandle, void *, const int *) = dlsym(egl, "eglCreateWindowSurface");
    EGLHandle (*context)(EGLHandle, EGLHandle, EGLHandle, const int *) = dlsym(egl, "eglCreateContext");
    EGLBoolean (*current)(EGLHandle, EGLHandle, EGLHandle, EGLHandle) = dlsym(egl, "eglMakeCurrent");
    EGLBoolean (*swap)(EGLHandle, EGLHandle) = dlsym(egl, "eglSwapBuffers");
    EGLBoolean (*destroy_surface)(EGLHandle, EGLHandle) = dlsym(egl, "eglDestroySurface");
    EGLBoolean (*destroy_context)(EGLHandle, EGLHandle) = dlsym(egl, "eglDestroyContext");
    EGLBoolean (*terminate)(EGLHandle) = dlsym(egl, "eglTerminate");
    unsigned (*error)(void) = dlsym(egl, "eglGetError");
    GLProc (*proc)(const char *) = dlsym(egl, "eglGetProcAddress");
    if (!display_for || !initialize || !choose || !bind || !window || !context
        || !current || !swap || !destroy_surface || !destroy_context || !terminate || !error || !proc) {
        fprintf(stderr, "The EGL library is missing required functions\n");
        dlclose(egl);
        return 1;
    }
    const char *stage = "eglInitialize";
    const int config_attrs[] = {
        EGL_SURFACE_TYPE, EGL_WINDOW_BIT, EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
        EGL_RED_SIZE, 8, EGL_GREEN_SIZE, 8, EGL_BLUE_SIZE, 8, EGL_NONE
    };
    const int surface_attrs[] = {EGL_NONE};
    const int context_attrs[] = {EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE};
    EGLHandle display = display_for(NULL), config = NULL, surface = NULL, ctx = NULL;
    void *gles = NULL;
    int major, minor, count = 0, rc = 1;
    if (!display || !initialize(display, &major, &minor)) goto done;
    printf("EGL %d.%d (%s)\n", major, minor, library);
    stage = "eglBindAPI/eglChooseConfig";
    if (!bind(EGL_OPENGL_ES_API) || !choose(display, config_attrs, &config, 1, &count) || !count) goto done;
    stage = "eglCreateWindowSurface(NULL)";
    puts(stage);
    if (!(surface = window(display, config, NULL, surface_attrs))) goto done;
    stage = "eglCreateContext/eglMakeCurrent";
    if (!(ctx = context(display, config, NULL, context_attrs)) || !current(display, surface, surface, ctx)) goto done;
    stage = "GLES function lookup";
    gles = open_gles();
    const unsigned char *(*str)(unsigned) = gl_symbol(gles, proc, "glGetString");
    void (*clear_color)(float, float, float, float) = gl_symbol(gles, proc, "glClearColor");
    void (*clear)(unsigned) = gl_symbol(gles, proc, "glClear");
    unsigned (*gl_error)(void) = gl_symbol(gles, proc, "glGetError");
    if (!str || !clear_color || !clear || !gl_error) goto done;
    const unsigned char *version = str(GL_VERSION), *renderer = str(GL_RENDERER);
    if (!version || !renderer) goto done;
    printf("GL_VERSION=%s GL_RENDERER=%s\n", version, renderer);
    stage = "eglSwapBuffers";
    puts(stage);
    for (int i = 0; i < 3; i++) {
        clear_color(i == 0, i == 1, i == 2, 1.0f);
        clear(GL_COLOR_BUFFER_BIT);
        unsigned gl_result = gl_error();
        if (gl_result) {
            fprintf(stderr, "GLES: glClear failed with 0x%x\n", gl_result);
            goto done;
        }
        if (!swap(display, surface)) goto done;
        sleep(1);
    }
    puts("EGL: presented three frames");
    rc = 0;
done:
    if (rc) fprintf(stderr, "%s: EGL 0x%x\n", stage, error());
    if (display) {
        if (ctx) {
            current(display, NULL, NULL, NULL);
            destroy_context(display, ctx);
        }
        if (surface) destroy_surface(display, surface);
        terminate(display);
    }
    if (gles) dlclose(gles);
    dlclose(egl);
    return rc;
}

static int controls(void) {
    glob_t devices = {0};
    struct pollfd pads[32];
    nfds_t used = 0;
    int seen = 0;
    if (glob("/dev/input/event*", 0, NULL, &devices) == 0) {
        for (size_t i = 0; i < devices.gl_pathc && used < 32; i++) {
            int fd = open(devices.gl_pathv[i], O_RDONLY | O_NONBLOCK | O_CLOEXEC);
            if (fd < 0) continue;
            unsigned char keys[(KEY_MAX + 8) / 8] = {0};
            char name[128] = {0};
            if (ioctl(fd, EVIOCGBIT(EV_KEY, sizeof keys), keys) < 0 ||
                    !(keys[BTN_SOUTH / 8] & (1u << (BTN_SOUTH % 8)))) {
                close(fd);
                continue;
            }
            ioctl(fd, EVIOCGNAME(sizeof name - 1), name);
            printf("Controller %zu: %s (%s)\n", (size_t)used, name, devices.gl_pathv[i]);
            pads[used++] = (struct pollfd){.fd = fd, .events = POLLIN};
        }
    }
    globfree(&devices);
    if (!used) {
        fprintf(stderr, "No accessible evdev controller with BTN_SOUTH was found\n");
        return 2;
    }
    puts("Move the analog sticks and press the buttons during the next 15 seconds.");
    struct timespec start, now;
    clock_gettime(CLOCK_MONOTONIC, &start);
    do {
        if (poll(pads, used, 200) < 0) break;
        for (nfds_t i = 0; i < used; i++) {
            if (!(pads[i].revents & POLLIN)) continue;
            struct input_event events[32];
            ssize_t bytes = read(pads[i].fd, events, sizeof events);
            for (ssize_t j = 0; bytes > 0 && j < bytes / (ssize_t)sizeof events[0]; j++) {
                if (events[j].type == EV_KEY || events[j].type == EV_ABS) {
                    printf("pad=%zu type=%u code=%u value=%d\n", (size_t)i, events[j].type, events[j].code, events[j].value);
                    seen++;
                }
            }
        }
        clock_gettime(CLOCK_MONOTONIC, &now);
    } while (now.tv_sec - start.tv_sec < 15);
    for (nfds_t i = 0; i < used; i++) close(pads[i].fd);
    printf("Events received: %d\n", seen);
    return seen ? 0 : 2;
}

int main(int argc, char **argv) {
    setvbuf(stdout, NULL, _IOLBF, 0);
    if (argc == 2 && !strcmp(argv[1], "--help")) {
        puts("horizon-probe --egl PATH | --input");
        return 0;
    }
    if (argc == 3 && !strcmp(argv[1], "--egl")) return graphics(argv[2]);
    if (argc == 2 && !strcmp(argv[1], "--input")) return controls();
    return 64;
}
