#include <dlfcn.h>
#include <fcntl.h>
#include <glob.h>
#include <linux/input.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

typedef void *EGLHandle;
typedef unsigned EGLBoolean;
typedef void (*GLProc)(void);

static int graphics(const char *library) {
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
        fprintf(stderr, "EGL incompleto\n");
        dlclose(egl);
        return 1;
    }
    const char *stage = "eglInitialize";
    const int config_attrs[] = {0x3033, 4, 0x3040, 0x40, 0x3024, 8, 0x3023, 8, 0x3022, 8, 0x3038};
    const int surface_attrs[] = {0x3038};
    const int context_attrs[] = {0x3098, 3, 0x3038};
    EGLHandle display = display_for(NULL), config = NULL, surface = NULL, ctx = NULL;
    int major, minor, count = 0, rc = 1;
    if (!display || !initialize(display, &major, &minor)) goto done;
    printf("EGL %d.%d (%s)\n", major, minor, library);
    stage = "eglBindAPI/eglChooseConfig";
    if (!bind(0x30a0) || !choose(display, config_attrs, &config, 1, &count) || !count) goto done;
    stage = "eglCreateWindowSurface(NULL)";
    if (!(surface = window(display, config, NULL, surface_attrs))) goto done;
    stage = "eglCreateContext/eglMakeCurrent";
    if (!(ctx = context(display, config, NULL, context_attrs)) || !current(display, surface, surface, ctx)) goto done;
    stage = "funções GLES";
    const unsigned char *(*str)(unsigned) = (void *)proc("glGetString");
    void (*clear_color)(float, float, float, float) = (void *)proc("glClearColor");
    void (*clear)(unsigned) = (void *)proc("glClear");
    if (!str || !clear_color || !clear) goto done;
    printf("GL_VERSION=%s GL_RENDERER=%s\n", str(0x1f02), str(0x1f01));
    stage = "eglSwapBuffers";
    for (int i = 0; i < 3; i++) {
        clear_color(i == 0, i == 1, i == 2, 1.0f);
        clear(0x4000);
        if (!swap(display, surface)) goto done;
        sleep(1);
    }
    puts("EGL: três quadros apresentados");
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
            printf("Controle %zu: %s (%s)\n", (size_t)used, name, devices.gl_pathv[i]);
            pads[used++] = (struct pollfd){.fd = fd, .events = POLLIN};
        }
    }
    globfree(&devices);
    if (!used) {
        fprintf(stderr, "Nenhum controle evdev acessível com BTN_SOUTH\n");
        return 2;
    }
    puts("Mexa nos analógicos e pressione os botões por 15 segundos.");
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
    printf("Eventos recebidos: %d\n", seen);
    return seen ? 0 : 2;
}

int main(int argc, char **argv) {
    setvbuf(stdout, NULL, _IOLBF, 0);
    if (argc == 2 && !strcmp(argv[1], "--help")) {
        puts("horizon-probe --egl CAMINHO | --input");
        return 0;
    }
    if (argc == 3 && !strcmp(argv[1], "--egl")) return graphics(argv[2]);
    if (argc == 2 && !strcmp(argv[1], "--input")) return controls();
    return 64;
}
