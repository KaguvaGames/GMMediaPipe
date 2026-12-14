/* GMCamera native frame hand-off, version 1. Plain C, no dependencies: copy this one file into your extension.
 *
 * Gives another native extension (GMMediaPipe, GMAR...) GMCamera's newest camera frame without a copy and without
 * going through GML, and lets it publish frames of its own as a camera. docs/FRAME_HANDOFF.md explains the rules.
 *
 *   const GMCameraFrameAPI* api = gmcamera_find_frame_api();       // NULL: GMCamera is not in this game
 *   GMCameraFrame f; f.struct_size = sizeof(f);
 *   if (api && api->acquire_latest(camera, last_id, &f) == GMCAMERA_OK) {
 *       ... read f.planes[] ...
 *       last_id = f.id;
 *       api->release(&f);
 *   }
 */
#ifndef GMCAMERA_FRAME_H
#define GMCAMERA_FRAME_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define GMCAMERA_FRAME_API_VERSION 1u

/* Results */
#define GMCAMERA_OK 0
#define GMCAMERA_NO_NEW_FRAME 1        /* nothing newer than after_id (or no frame yet) */
#define GMCAMERA_TIMEOUT 2             /* wait_frame: no newer frame in time */
#define GMCAMERA_INVALID_CAMERA (-1)   /* not an open camera handle (also: closed while waiting) */
#define GMCAMERA_INVALID_ARGUMENT (-2)
#define GMCAMERA_TOO_MANY_HELD (-3)    /* this camera has GMCAMERA_MAX_HELD frames not released yet */

#define GMCAMERA_MAX_HELD 8            /* frames one camera may have acquired and not released, all users together */

/* GMCameraFrame.format: only these two, whatever the camera delivers */
#define GMCAMERA_FORMAT_NV12 1         /* planes[0] = Y (w x h), planes[1] = U,V interleaved (w/2 x h/2 pairs) */
#define GMCAMERA_FORMAT_RGBA8 2        /* planes[0] = R,G,B,A bytes in memory order */

/* GMCameraFrame.matrix (NV12) */
#define GMCAMERA_MATRIX_BT601 0
#define GMCAMERA_MATRIX_BT709 1

#define GMCAMERA_FACING_UNKNOWN 0
#define GMCAMERA_FACING_FRONT 1
#define GMCAMERA_FACING_BACK 2
#define GMCAMERA_FACING_EXTERNAL 3

typedef struct GMCameraFrame {
    uint32_t struct_size;      /* in: sizeof(GMCameraFrame) (lets later versions add fields at the end) */
    int32_t camera;            /* the handle device_camera_open returned */
    uint64_t id;               /* 1, 2, 3... per open camera. A gap means frames you did not see */
    int64_t timestamp_ns;      /* when it was captured: monotonic, only for differences within one camera */
    int32_t width;             /* stored size, BEFORE rotation; always even */
    int32_t height;
    int32_t format;            /* GMCAMERA_FORMAT_* */
    int32_t rotation;          /* 0 / 90 / 180 / 270: turn the stored picture this much CLOCKWISE to stand upright */
    int32_t mirrored;          /* 1: the game shows it flipped left-right (selfie view) AFTER the rotation. The pixels
                                  here are never flipped */
    int32_t facing;            /* GMCAMERA_FACING_* */
    int32_t matrix;            /* GMCAMERA_MATRIX_* */
    int32_t full_range;        /* 1: Y is 0-255; 0: Y is 16-235 */
    int32_t plane_count;       /* NV12 2, RGBA8 1 */
    const uint8_t* planes[3];  /* read only, valid until release() */
    int32_t strides[3];        /* bytes per row of each plane (can be more than the row needs) */
    void* native_buffer;       /* iOS: the CVPixelBufferRef behind the planes when there is one, else NULL. Valid
                                  until release(); CVPixelBufferRetain it to keep it longer */
    void* internal_ref;        /* GMCamera's: don't touch */
} GMCameraFrame;

/* What source_push takes. The planes are copied before it returns. */
typedef struct GMCameraSourceFrame {
    uint32_t struct_size;      /* sizeof(GMCameraSourceFrame) */
    int32_t width, height;     /* even, 16 to 8192 */
    int32_t format;            /* GMCAMERA_FORMAT_NV12 or GMCAMERA_FORMAT_RGBA8 */
    int32_t rotation;          /* as in GMCameraFrame */
    int32_t matrix;
    int32_t full_range;
    int64_t timestamp_ns;      /* 0 = now */
    const uint8_t* planes[3];
    int32_t strides[3];
} GMCameraSourceFrame;

typedef struct GMCameraFrameAPI {
    uint32_t struct_size;
    uint32_t version;          /* GMCAMERA_FRAME_API_VERSION of the GMCamera in the game */

    /* Every function may be called from any thread and never blocks on the camera (except wait_frame). */

    /* The newest frame, if its id is greater than after_id (0 = any). GMCAMERA_OK: release(out) when done. */
    int32_t (*acquire_latest)(int32_t camera, uint64_t after_id, GMCameraFrame* out);

    /* The same, but sleeps up to timeout_ms for a newer frame. For your own worker thread, never the game's.
       Returns GMCAMERA_INVALID_CAMERA at once when the camera is closed meanwhile. */
    int32_t (*wait_frame)(int32_t camera, uint64_t after_id, int32_t timeout_ms, GMCameraFrame* out);

    /* Gives a frame back (clears out->internal_ref and the planes: releasing it twice is harmless). Frames stay
       valid after the camera closed, until they are released. */
    void (*release)(GMCameraFrame* frame);

    /* Writes a frame upright (rotation applied, and the mirror flip when mirror is not 0) as tight RGBA8:
       width * height * 4 bytes of the UPRIGHT size (swapped for 90 / 270). Returns the bytes needed, also when out is
       NULL or capacity is too small (then nothing is written). */
    int64_t (*convert_rgba_upright)(const GMCameraFrame* frame, int32_t mirror, uint8_t* out, int64_t capacity);

    /* Handles of the open cameras: fills at most capacity, returns how many there are. */
    int32_t (*open_cameras)(int32_t* out, int32_t capacity);

    /* Publish frames as a camera: it shows up in device_camera_get_devices() under id ("ext:" is put in front) and
       the game opens it like any other. Returns a source handle > 0, or a negative GMCAMERA_* error. */
    int32_t (*source_create)(const char* id, const char* name, int32_t facing, int32_t width, int32_t height, int32_t fps);
    /* Cheap (no copy) while nobody has the source open: then it returns GMCAMERA_NO_NEW_FRAME. */
    int32_t (*source_push)(int32_t source, const GMCameraSourceFrame* frame);
    /* The device disappears; cameras open on it get a Disconnected event. */
    void (*source_destroy)(int32_t source);
} GMCameraFrameAPI;

/* The one symbol GMCamera exports. NULL when version is newer than GMCamera knows. */
typedef const GMCameraFrameAPI* (*GMCameraGetFrameAPIFn)(uint32_t version);

#ifdef GMCAMERA_BUILD
#  if defined(_WIN32)
__declspec(dllexport) const GMCameraFrameAPI* gmcamera_get_frame_api(uint32_t version);
#  else
__attribute__((visibility("default"), used)) const GMCameraFrameAPI* gmcamera_get_frame_api(uint32_t version);
#  endif
#else

/* Finds GMCamera in the running game without linking to it (your extension still loads when GMCamera is missing).
   Call it when you first need it, not while your library loads. GMCamera must be loaded by then: any device_camera_*
   call from GML is enough on every platform. */
#  if defined(_WIN32)
#    include <windows.h>
static const GMCameraFrameAPI* gmcamera_find_frame_api(void) {
    HMODULE m = GetModuleHandleW(L"GMCamera.dll");
    GMCameraGetFrameAPIFn fn = NULL;
    if (m) {
        FARPROC p = GetProcAddress(m, "gmcamera_get_frame_api");
        *(FARPROC*)(void*)&fn = p;
    }
    return fn ? fn(GMCAMERA_FRAME_API_VERSION) : NULL;
}
#  else
#    include <dlfcn.h>
#    if defined(__APPLE__)
#      include <TargetConditionals.h>
#      include <mach-o/dyld.h>
#      include <string.h>
#    endif
static const GMCameraFrameAPI* gmcamera_find_frame_api(void) {
    void* p = dlsym(RTLD_DEFAULT, "gmcamera_get_frame_api"); /* iOS: linked into the game itself */
#    if defined(__APPLE__) && TARGET_OS_OSX
    if (!p) { /* GameMaker opens extensions with a full path: look for the image that is already loaded */
        uint32_t i, n = _dyld_image_count();
        for (i = 0; i < n && !p; i++) {
            const char* name = _dyld_get_image_name(i);
            const char* base = name ? strrchr(name, '/') : NULL;
            base = base ? base + 1 : name;
            if (base && strcasecmp(base, "libGMCamera.dylib") == 0) {
                void* h = dlopen(name, RTLD_NOW | RTLD_NOLOAD);
                if (h) p = dlsym(h, "gmcamera_get_frame_api");
            }
        }
    }
#    elif !defined(__APPLE__)
    if (!p) { /* Android, Linux: by its soname */
        void* h = dlopen("libGMCamera.so", RTLD_NOW | RTLD_NOLOAD);
        if (h) p = dlsym(h, "gmcamera_get_frame_api");
    }
#    endif
    if (!p) return NULL;
    {
        GMCameraGetFrameAPIFn fn;
        *(void**)(&fn) = p;
        return fn(GMCAMERA_FRAME_API_VERSION);
    }
}
#  endif
#endif

#ifdef __cplusplus
}
#endif
#endif
