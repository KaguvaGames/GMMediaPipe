// GMMediaPipe for HTML5: the same mediapipe_* API on Google's @mediapipe/tasks-vision (JavaScript + WebAssembly).
//
// GameMaker calls these functions by the extension's external names (__EXT_NATIVE__<name>). Arguments and structs
// travel packed in buffers (ArrayBuffers on HTML5), calls back into GML in extgen's wire format, which ExtensionCore's
// dispatcher fetches every frame through __GMMediaPipe_invocation_handler.
//
// MediaPipe's files are included files: <html5game>/mediapipe/web/{vision_bundle.js, vision_wasm_internal.js, .wasm}.
// Nothing comes from another server. They are fetched when the first task is created, not at game start.
//
// Image tasks run in the page (the call answers straight away). Every Live task has a Web Worker of its own, so the
// game keeps its frame rate; where workers can't be used it runs in the page, between two frames.
(function (global) {
    "use strict";

    var VERSION = "1.0.0", LIBRARY = "0.10.33";
    var S = { Ok: 0, NotSupported: -1, LibraryMissing: -2, InvalidHandle: -3, InvalidArgument: -4, ModelNotFound: -5,
        ModelInvalid: -6, NotReady: -7, WrongMode: -8, BufferTooSmall: -9, OutOfRange: -10, NoData: -11,
        InferenceFailed: -12, Cancelled: -13, TooMany: -14, CameraNotFound: -15 };
    var OBJECT_DETECTOR = 5, IMAGE_SEGMENTER = 6, TASK_TYPES = 7, LIVE = 1;
    var MAX_TASKS = 64, RESULTS_PER_TASK = 8, MAX_SIDE = 16384;

    var T_ARRAY = 254, T_TYPED_STRUCT = 249, CMD_CALL = 1, CMD_RELEASE = 2;
    var CODEC_TASK_INFO = 1, CODEC_RESULT_INFO = 2;

    // The folder this file is in (GameMaker's html5game folder): the included files are beside it
    var base = (function () {
        var doc = global.document, src = doc && doc.currentScript && doc.currentScript.src;
        if (!src && doc) {
            var all = doc.getElementsByTagName("script");
            for (var i = 0; i < all.length; i++) if (/GMMediaPipe\.js/.test(all[i].src)) src = all[i].src;
        }
        return src ? src.replace(/[?#].*$/, "").replace(/[^\/]*$/, "") : new URL("html5game/", doc ? doc.baseURI : undefined).href;
    })();

    // ---- the engine: one MediaPipe task. Also runs inside the workers, from its source text: it must use nothing
    // ---- from outside itself
    function makeEngine() {
        var LANDMARKS = 5;
        var task = null, type = 0, live = false, opt = null, turnCanvas = null;

        function problem(status, e) {
            var text = e && e.message ? e.message : (e && e.type ? "could not load a file of MediaPipe" : String(e));
            return { status: status, message: text };
        }

        function load(cfg) {
            type = cfg.type; opt = cfg.options; live = opt.mode === 1;
            return import(cfg.base + "vision_bundle.js").then(function (vision) {
                return vision.FilesetResolver.forVisionTasks(cfg.base.replace(/\/$/, "")).then(function (files) {
                    var o = { baseOptions: { modelAssetBuffer: new Uint8Array(cfg.model), delegate: opt.delegate === 1 ? "GPU" : "CPU" },
                        runningMode: live ? "VIDEO" : "IMAGE" };
                    var names = {};
                    if (opt.allow.length) names.categoryAllowlist = opt.allow;
                    if (opt.deny.length) names.categoryDenylist = opt.deny;
                    switch (type) {
                        case 0: case 1:
                            o.numHands = opt.max_results;
                            o.minHandDetectionConfidence = opt.min_detection;
                            o.minHandPresenceConfidence = opt.min_presence;
                            o.minTrackingConfidence = opt.min_tracking;
                            if (type === 1) o.cannedGesturesClassifierOptions = names;
                            break;
                        case 2:
                            o.numPoses = opt.max_results;
                            o.minPoseDetectionConfidence = opt.min_detection;
                            o.minPosePresenceConfidence = opt.min_presence;
                            o.minTrackingConfidence = opt.min_tracking;
                            o.outputSegmentationMasks = opt.pose_masks;
                            break;
                        case 3:
                            o.numFaces = opt.max_results;
                            o.minFaceDetectionConfidence = opt.min_detection;
                            o.minFacePresenceConfidence = opt.min_presence;
                            o.minTrackingConfidence = opt.min_tracking;
                            o.outputFaceBlendshapes = opt.blendshapes;
                            o.outputFacialTransformationMatrixes = opt.transforms;
                            break;
                        case 4:
                            o.minDetectionConfidence = opt.min_detection;
                            o.minSuppressionThreshold = opt.min_suppression;
                            break;
                        case 5:
                            o.maxResults = opt.max_results;
                            o.scoreThreshold = opt.min_detection;
                            if (names.categoryAllowlist) o.categoryAllowlist = names.categoryAllowlist;
                            if (names.categoryDenylist) o.categoryDenylist = names.categoryDenylist;
                            break;
                        case 6:
                            o.outputConfidenceMasks = true;    // the category mask is made here, as on the other platforms
                            o.outputCategoryMask = false;
                            break;
                    }
                    var Class = [vision.HandLandmarker, vision.GestureRecognizer, vision.PoseLandmarker, vision.FaceLandmarker,
                        vision.FaceDetector, vision.ObjectDetector, vision.ImageSegmenter][type];
                    return Class.createFromOptions(files, o).then(function (t) {
                        task = t;
                        return { labels: type === 6 && t.getLabels ? t.getLabels() : [] };
                    }, function (e) {
                        // a script or wasm file that did not arrive, or the model's fault
                        var text = e && e.message ? e.message : "";
                        throw problem(!text || /ModuleFactory|fetching of the wasm|WebAssembly|document is not defined/i.test(text) ? -2 : -6, e);
                    });
                });
            }).catch(function (e) { throw e && e.status ? e : problem(-2, e); });
        }

        // ---- pictures -------------------------------------------------------------------------------------------------
        // Every format -> RGBA, opaque
        function convert(p) {
            var w = p.width, h = p.height, s = p.stride, src = p.bytes, out = new Uint8ClampedArray(w * h * 4), o = 0, x, y, i;
            function yuv(Y, U, V) {
                var c = 298 * (Y - 16), e = U - 128, f = V - 128;
                out[o] = (c + 409 * f + 128) >> 8;
                out[o + 1] = (c - 100 * e - 208 * f + 128) >> 8;
                out[o + 2] = (c + 516 * e + 128) >> 8;
                out[o + 3] = 255;
                o += 4;
            }
            for (y = 0; y < h; y++) {
                var row = s * y;
                switch (p.format) {
                    case 0: out.set(src.subarray(row, row + w * 4), o); for (x = 0; x < w; x++, o += 4) out[o + 3] = 255; break;
                    case 1: for (x = 0, i = row; x < w; x++, i += 4, o += 4) { out[o] = src[i + 2]; out[o + 1] = src[i + 1]; out[o + 2] = src[i]; out[o + 3] = 255; } break;
                    case 2: for (x = 0, i = row; x < w; x++, i += 3, o += 4) { out[o] = src[i]; out[o + 1] = src[i + 1]; out[o + 2] = src[i + 2]; out[o + 3] = 255; } break;
                    case 3: for (x = 0; x < w; x++, o += 4) { out[o] = out[o + 1] = out[o + 2] = src[row + x]; out[o + 3] = 255; } break;
                    case 4: case 5:
                        var uv = s * h + s * (y >> 1), u = p.format === 4 ? 0 : 1;
                        for (x = 0; x < w; x++) { i = uv + (x >> 1) * 2; yuv(src[row + x], src[i + u], src[i + 1 - u]); }
                        break;
                    case 6:
                        var cs = s >> 1, pu = s * h + cs * (y >> 1), pv = pu + cs * ((h + 1) >> 1);
                        for (x = 0; x < w; x++) yuv(src[row + x], src[pu + (x >> 1)], src[pv + (x >> 1)]);
                        break;
                    case 7: for (x = 0; x < w; x++) { i = row + (x >> 1) * 4; yuv(src[i + (x & 1) * 2], src[i + 1], src[i + 3]); } break;
                }
            }
            return out;
        }

        // The picture is turned upright here and the results are turned back (see src/core/mp_image.h for the reason)
        function turnPixels(rgba, w, h, rotation) {
            var s = new Uint32Array(rgba.buffer), d = new Uint32Array(s.length), W = rotation === 180 ? w : h, i = 0;
            var start = rotation === 90 ? W - 1 : rotation === 180 ? w * h - 1 : W * (w - 1);
            var right = rotation === 90 ? W : rotation === 180 ? -1 : -W, down = rotation === 90 ? -1 : rotation === 180 ? -W : 1;
            for (var y = 0; y < h; y++) for (var x = 0, o = start + down * y; x < w; x++, o += right) d[o] = s[i++];
            return new Uint8ClampedArray(d.buffer);
        }

        function upright(p) {
            var side = p.rotation === 90 || p.rotation === 270, w = p.width, h = p.height;
            // Tasks with masks: both sides must be multiples of 4, or MediaPipe aborts while it reads the mask
            var masks = type === 6 || (type === 2 && opt.pose_masks);
            if (p.bitmap) {
                w = p.bitmap.width; h = p.bitmap.height;
                if (p.rotation === 0 && !(masks && ((w | h) & 3))) return p.bitmap;
                if (!turnCanvas) turnCanvas = typeof OffscreenCanvas !== "undefined" ? new OffscreenCanvas(1, 1) : document.createElement("canvas");
                turnCanvas.width = side ? h : w;
                turnCanvas.height = side ? w : h;
                if (masks) { turnCanvas.width = (turnCanvas.width + 3) & ~3; turnCanvas.height = (turnCanvas.height + 3) & ~3; }
                var c = turnCanvas.getContext("2d");
                c.translate(turnCanvas.width / 2, turnCanvas.height / 2);
                c.rotate(p.rotation * Math.PI / 180);
                if (masks) { w = side ? turnCanvas.height : turnCanvas.width; h = side ? turnCanvas.width : turnCanvas.height; }
                c.drawImage(p.bitmap, -w / 2, -h / 2, w, h);
                return turnCanvas;
            }
            var rgba = convert(p);
            if (p.rotation !== 0) rgba = turnPixels(rgba, w, h, p.rotation);
            var iw = side ? h : w, ih = side ? w : h;
            if (masks && ((iw | ih) & 3)) {
                var W = (iw + 3) & ~3, H = (ih + 3) & ~3, s = new Uint32Array(rgba.buffer), d = new Uint32Array(W * H), i = 0;
                for (var y = 0; y < H; y++) for (var x = 0, row = Math.floor(y * ih / H) * iw; x < W; x++) d[i++] = s[row + Math.floor(x * iw / W)];
                return new ImageData(new Uint8ClampedArray(d.buffer), W, H);
            }
            return new ImageData(rgba, iw, ih);
        }

        // ---- results --------------------------------------------------------------------------------------------------
        function pointsBack(a, stride, rotation) {
            for (var i = 0; i + 1 < a.length; i += stride) {
                var x = a[i], y = a[i + 1];
                if (rotation === 90) { a[i] = y; a[i + 1] = 1 - x; }
                else if (rotation === 180) { a[i] = 1 - x; a[i + 1] = 1 - y; }
                else if (rotation === 270) { a[i] = 1 - y; a[i + 1] = x; }
            }
            return a;
        }

        function landmarks(list) {
            var a = new Float32Array(list.length * LANDMARKS);
            list.forEach(function (l, i) {
                i *= LANDMARKS;
                a[i] = l.x; a[i + 1] = l.y; a[i + 2] = l.z; 
                // only the pose model says whether a landmark can be seen, and only as visibility in browsers
                a[i + 3] = type === 2 ? l.visibility : 1; a[i + 4] = 1;
            });
            return a;
        }

        function categories(list) {
            return (list || []).map(function (c) { return { index: c.index, score: c.score, name: c.categoryName || "" }; });
        }

        function item() { return { landmarks: [], world: [], handedness: [], gestures: [], objects: [], blendshapes: [], transform: [], box: [], keypoints: [] }; }

        function takeMasks(list, rotation, out) {
            (list || []).forEach(function (m) {
                var uw = m.width, uh = m.height, f = m.getAsFloat32Array(), side = rotation === 90 || rotation === 270;
                var w = side ? uh : uw, h = side ? uw : uh, d = new Float32Array(uw * uh), i = 0;
                if (rotation === 0) d.set(f.length === d.length ? f : f.subarray(0, d.length));
                else for (var y = 0; y < h; y++) for (var x = 0; x < w; x++)
                    d[i++] = rotation === 90 ? f[x * uw + uw - 1 - y] : rotation === 180 ? f[(uh - 1 - y) * uw + uw - 1 - x] : f[(uh - 1 - x) * uw + y];
                out.mask_width = w; out.mask_height = h;
                out.masks.push(d);
                m.close();
            });
        }

        function categoryMask(masks) {
            var n = masks[0].length, out = new Uint8Array(n), i, c;
            if (masks.length === 1) { for (i = 0; i < n; i++) out[i] = masks[0][i] > 0.5 ? 1 : 0; return out; }
            var best = masks[0].slice();
            for (c = 1; c < masks.length && c < 256; c++) for (i = 0; i < n; i++) if (masks[c][i] > best[i]) { best[i] = masks[c][i]; out[i] = c; }
            return out;
        }

        function run(p, time) {
            var t0 = performance.now(), rotation = p.rotation, out = { items: [], masks: [], category_mask: null, mask_width: 0, mask_height: 0 };
            var image = upright(p), r;
            switch (type) {
                case 1: r = live ? task.recognizeForVideo(image, time) : task.recognize(image); break;
                case 6: r = live ? task.segmentForVideo(image, time) : task.segment(image); break;
                default: r = live ? task.detectForVideo(image, time) : task.detect(image); break;
            }
            switch (type) {
                case 0: case 1:
                    out.items = r.landmarks.map(function (l, i) {
                        var it = item();
                        it.landmarks = pointsBack(landmarks(l), LANDMARKS, rotation);
                        if (r.worldLandmarks && r.worldLandmarks[i]) it.world = landmarks(r.worldLandmarks[i]);
                        it.handedness = categories((r.handedness || r.handednesses || [])[i]);
                        if (type === 1) it.gestures = categories(r.gestures[i]);
                        return it;
                    });
                    break;
                case 2:
                    out.items = r.landmarks.map(function (l, i) {
                        var it = item();
                        it.landmarks = pointsBack(landmarks(l), LANDMARKS, rotation);
                        if (r.worldLandmarks && r.worldLandmarks[i]) it.world = landmarks(r.worldLandmarks[i]);
                        return it;
                    });
                    takeMasks(r.segmentationMasks, rotation, out);
                    break;
                case 3:
                    out.items = r.faceLandmarks.map(function (l, i) {
                        var it = item();
                        it.landmarks = pointsBack(landmarks(l), LANDMARKS, rotation);
                        if (r.faceBlendshapes && r.faceBlendshapes[i]) it.blendshapes = categories(r.faceBlendshapes[i].categories).sort(function (a, b) { return a.index - b.index; });
                        var m = r.facialTransformationMatrixes && r.facialTransformationMatrixes[i];
                        if (m && m.data.length === 16) it.transform = new Float32Array(m.data);
                        return it;
                    });
                    break;
                case 4: case 5:
                    out.items = r.detections.map(function (d) {
                        var it = item(), b = d.boundingBox, w = image.width, h = image.height;
                        it.objects = categories(d.categories);
                        var c = pointsBack([b.originX / w, b.originY / h, (b.originX + b.width) / w, (b.originY + b.height) / h], 2, rotation);
                        it.box = new Float32Array([Math.min(c[0], c[2]), Math.min(c[1], c[3]), Math.abs(c[2] - c[0]), Math.abs(c[3] - c[1]),
                            it.objects.length ? it.objects[0].score : 0]);
                        var k = [];
                        (d.keypoints || []).forEach(function (q) { k.push(q.x, q.y); });
                        it.keypoints = new Float32Array(pointsBack(k, 2, rotation));
                        return it;
                    });
                    if (type === 4) out.items.length = Math.min(out.items.length, opt.max_results);
                    break;
                case 6:
                    takeMasks(r.confidenceMasks, rotation, out);
                    if (opt.category_mask && out.masks.length) out.category_mask = categoryMask(out.masks);
                    if (!opt.confidence_masks) out.masks = [];
                    break;
            }
            if (p.bitmap) p.bitmap.close();
            out.inference_ms = performance.now() - t0;
            return out;
        }

        return { load: load, run: run, close: function () { if (task) { try { task.close(); } catch (e) { /* already gone */ } } task = null; } };
    }

    // What a worker does with an engine: {load} -> {ready}, {picture, time} -> {result}
    function workerMain(makeEngine) {
        var engine = makeEngine();
        self.onmessage = function (e) {
            var m = e.data;
            if (m.load) engine.load(m.load).then(function (r) { self.postMessage({ ready: r }); }, function (x) { self.postMessage({ failed: x }); });
            else {
                var r;
                try { r = engine.run(m.picture, m.time); } catch (x) { self.postMessage({ error: String(x && x.message || x) }); return; }
                self.postMessage({ result: r }, r.masks.map(function (a) { return a.buffer; }));
            }
        };
    }

    // ---- state --------------------------------------------------------------------------------------------------------
    var lastError = "", nextHandle = 1, pending = null;
    var tasks = {}, results = {}, queue = [];
    var utf8 = new TextEncoder(), utf8d = new TextDecoder();
    // MediaPipe's loader passes its module through a global variable: in the page, one task loads at a time
    var pageLoads = Promise.resolve();
    var workerUrl = "";

    function fail(status, text) { lastError = text; return status; }
    function ok(v) { lastError = ""; return v === undefined ? S.Ok : v; }
    function int(v) { v = Number(v); return isFinite(v) && Math.abs(v) < 2e9 ? Math.trunc(v) : -1; }
    function getTask(h) { return tasks[Number(h)] || null; }
    function getResult(h) { return results[Number(h)] || null; }
    function noTask() { return fail(S.InvalidHandle, "not a task"); }
    function noResult() { return fail(S.InvalidHandle, "not a result, or it was replaced by newer ones"); }
    function badOffset() { return fail(S.BufferTooSmall, "the offset is outside the buffer, or the buffer does not exist"); }

    function availability() {
        if (typeof WebAssembly !== "object" || typeof Promise !== "function") return fail(S.NotSupported, "this browser has no WebAssembly");
        return ok();
    }

    // ---- wire ---------------------------------------------------------------------------------------------------------
    function Reader(ab, size) { this.v = new DataView(ab, 0, Math.min(Number(size), ab.byteLength)); this.o = 0; }
    Reader.prototype.s32 = function () { var x = this.v.getInt32(this.o, true); this.o += 4; return x; };
    Reader.prototype.f64 = function () { var x = this.v.getFloat64(this.o, true); this.o += 8; return x; };
    Reader.prototype.flag = function () { return this.v.getUint8(this.o++) !== 0; };
    Reader.prototype.handle = function () { var b = new Uint8Array(this.v.buffer, this.o, 8).slice(); this.o += 8; return b; };
    Reader.prototype.str = function () {
        var n = this.v.getUint32(this.o, true), s = utf8d.decode(new Uint8Array(this.v.buffer, this.o + 4, n));
        this.o += 4 + n + 1;    // buffer_string writes a terminating 0
        return s;
    };
    Reader.prototype.maybe = function (kind, other) { return this.flag() ? this[kind]() : other; };

    function Writer() { this.a = []; }
    Writer.prototype.u8 = function (v) { this.a.push(v & 255); return this; };
    Writer.prototype.flag = function (v) { return this.u8(v ? 1 : 0); };
    Writer.prototype.u16 = function (v) { return this.u8(v).u8(v >> 8); };
    Writer.prototype.s32 = function (v) { return this.u16(v).u16(v >> 16); };
    Writer.prototype.bytes = function (b) { for (var i = 0; i < b.length; i++) this.a.push(b[i]); return this; };
    Writer.prototype.f64 = function (v) { return this.bytes(new Uint8Array(new Float64Array([v]).buffer)); };
    Writer.prototype.str = function (s) { var b = utf8.encode(s); return this.s32(b.length).bytes(b).u8(0); };

    function writeTo(w, ab, size) {
        if (!(ab instanceof ArrayBuffer) || w.a.length > Math.min(Number(size), ab.byteLength)) return -w.a.length;
        new Uint8Array(ab).set(w.a);
        return w.a.length;
    }

    function writeTaskInfo(w, i) {
        return w.s32(i.task).s32(i.task_type).flag(i.status === S.Ok).s32(i.status).str(i.error_message).f64(i.load_ms);
    }
    function writeResultInfo(w, i) {
        return w.s32(i.task).s32(i.result).s32(i.task_type).flag(i.status === S.Ok).s32(i.status).str(i.error_message).s32(i.item_count)
            .s32(i.landmark_count).s32(i.mask_count).flag(i.has_category_mask).s32(i.mask_width).s32(i.mask_height).s32(i.image_width)
            .s32(i.image_height).s32(i.rotation).flag(i.mirrored).f64(i.timestamp).f64(i.inference_ms);
    }

    // Queues a call of a GML function with one struct
    function call(handle, codec, write, info) {
        if (!handle) return;
        var w = new Writer();
        w.bytes(handle).u8(CMD_CALL).u8(T_ARRAY).u16(1).u8(T_TYPED_STRUCT).s32(codec);
        queue.push(write(w, info).a);
    }
    function release(handle) { if (handle) queue.push(new Writer().bytes(handle).u8(CMD_RELEASE).a); }

    function readOptions(type, r) {
        var o = { mode: 0, delegate: 0, max_results: type === OBJECT_DETECTOR ? 5 : 1, min_detection: 0.5, min_presence: 0.5, min_tracking: 0.5,
            min_suppression: 0.5, blendshapes: false, transforms: false, pose_masks: false, confidence_masks: true, category_mask: false, allow: [], deny: [] };
        if (!r.flag()) return o;
        o.mode = int(r.maybe("f64", o.mode));
        o.delegate = int(r.maybe("f64", o.delegate));
        o.max_results = int(r.maybe("f64", o.max_results));
        ["min_detection", "min_presence", "min_tracking", "min_suppression"].forEach(function (k) { o[k] = r.maybe("f64", o[k]); });
        ["blendshapes", "transforms", "pose_masks", "confidence_masks", "category_mask"].forEach(function (k) { o[k] = r.maybe("flag", o[k]); });
        ["allow", "deny"].forEach(function (k) {
            o[k] = r.maybe("str", "").split(",").map(function (s) { return s.trim(); }).filter(function (s) { return s !== ""; });
        });
        return o;
    }

    // ---- tasks --------------------------------------------------------------------------------------------------------
    function resolve(path) {
        if (/^[a-z][a-z0-9+.\-]*:/i.test(path) || path.charAt(0) === "/") return path;
        return base + path.replace(/\\/g, "/").split("/").map(encodeURIComponent).join("/");
    }

    function fetchModel(t) {
        if (t.model) return Promise.resolve(t.model);
        return fetch(resolve(t.path)).then(function (r) {
            if (!r.ok) throw 0;
            return r.arrayBuffer();
        }).catch(function () { throw { status: S.ModelNotFound, message: "model file not found: " + t.path }; });
    }

    function loadInPage(t, cfg) {
        t.engine = makeEngine();
        var mine = pageLoads.then(function () { return t.gone ? { labels: [] } : t.engine.load(cfg); });
        pageLoads = mine.catch(function () { });
        return mine;
    }

    function loadInWorker(t, cfg) {
        if (!workerUrl) workerUrl = URL.createObjectURL(new Blob(["(" + workerMain.toString() + ")(" + makeEngine.toString() + ");"], { type: "text/javascript" }));
        return new Promise(function (done, failed) {
            var w = t.worker = new Worker(workerUrl);
            w.onmessage = function (e) {
                var m = e.data;
                if (m.ready) done(m.ready);
                else if (m.failed) failed(m.failed);
                else finished(t, m.error, m.result);
            };
            w.onerror = function (e) {
                if (e.preventDefault) e.preventDefault();
                if (t.ready) finished(t, "the worker stopped: " + e.message); else failed({ status: S.LibraryMissing, message: "no worker: " + e.message });
            };
            w.postMessage({ load: cfg });
        }).catch(function (x) {
            // wrong model: final. Anything else (a page that forbids workers, no canvas in workers): try in the page
            t.worker.terminate();
            t.worker = null;
            if (x.status === S.ModelInvalid || t.gone) throw x;
            return loadInPage(t, cfg);
        });
    }

    function create(type, path, model, o, callback) {
        function refuse(status, text) { release(callback); return fail(status, text); }
        if (type < 0 || type >= TASK_TYPES) return refuse(S.InvalidArgument, "unknown task type " + type);
        if (!model && path === "") return refuse(S.InvalidArgument, "the model path is empty");
        if (o.mode !== 0 && o.mode !== 1) return refuse(S.InvalidArgument, "mode must be a MediaPipeMode value");
        if (o.delegate !== 0 && o.delegate !== 1) return refuse(S.InvalidArgument, "delegate must be a MediaPipeDelegate value");
        if (o.max_results < 1 || o.max_results > 1000) return refuse(S.InvalidArgument, "max_results must be between 1 and 1000");
        if ([o.min_detection, o.min_presence, o.min_tracking, o.min_suppression].some(function (v) { return !(v >= 0 && v <= 1); }))
            return refuse(S.InvalidArgument, "confidences must be between 0 and 1");
        if (o.allow.length && o.deny.length) return refuse(S.InvalidArgument, "use allow or deny, not both");
        if (type === IMAGE_SEGMENTER && !o.confidence_masks && !o.category_mask)
            return refuse(S.InvalidArgument, "the segmenter needs confidence_masks or category_mask");
        var a = availability();
        if (a !== S.Ok) { release(callback); return a; }
        if (Object.keys(tasks).length >= MAX_TASKS) return refuse(S.TooMany, "64 tasks exist already");

        var t = { handle: nextHandle++, type: type, path: path, model: model, options: o, callback: callback, listener: null, engine: null,
            worker: null, ready: false, gone: false, labels: [], waiting: null, current: null, results: [], camera: 0, cameraFrame: 0, grabbing: false,
            lastTime: -1, timeOffset: 0, started: performance.now(), totalMs: 0,
            stats: { submitted: 0, processed: 0, dropped: 0, failed: 0, last_ms: 0, average_ms: 0 } };
        tasks[t.handle] = t;
        fetchModel(t).then(function (bytes) {
            if (t.gone) return null;
            if (bytes.byteLength < 8) throw { status: S.ModelInvalid, message: "the model is empty or damaged" };
            t.model = null;
            var cfg = { base: base + "mediapipe/web/", type: type, options: o, model: bytes };
            return o.mode === LIVE && typeof Worker === "function" ? loadInWorker(t, cfg) : loadInPage(t, cfg);
        }).then(function (r) {
            if (t.gone) { shut(t); return; }
            t.labels = r.labels;
            t.ready = true;
            loaded(t, S.Ok, "");
        }, function (x) {
            if (!t.gone) loaded(t, x.status || S.LibraryMissing, x.message || String(x));
        });
        return ok(t.handle);
    }

    // The creation callback: exactly once
    function loaded(t, status, text) {
        if (!t.callback) return;
        call(t.callback, CODEC_TASK_INFO, writeTaskInfo, { task: t.handle, task_type: t.type, status: status, error_message: text, load_ms: performance.now() - t.started });
        release(t.callback);
        t.callback = null;
    }

    function shut(t) {
        if (t.worker) { t.worker.terminate(); t.worker = null; }
        if (t.engine) { t.engine.close(); t.engine = null; }
    }

    function destroy(h) {
        var t = getTask(h);
        if (!t) return noTask();
        delete tasks[t.handle];
        t.gone = true;
        t.waiting = null;
        loaded(t, S.Cancelled, "the task was destroyed while it was loading");
        if (t.listener) { release(t.listener); t.listener = null; }
        t.results.forEach(function (r) { delete results[r]; });
        if (t.ready || t.worker) shut(t);    // an engine that is still loading in the page is closed when it is done
        t.ready = false;
        return ok();
    }

    // ---- pictures in --------------------------------------------------------------------------------------------------
    function minStride(w, format) {
        switch (format) {
            case 0: case 1: return w * 4;
            case 2: return w * 3;
            case 7: return ((w + 1) >> 1) * 4;
            case 4: case 5: case 6: return ((w + 1) >> 1) * 2;
            default: return w;
        }
    }

    // Checks a picture in the queued buffer and copies its bytes. A negative status when it is refused
    function takePicture(b, r) {
        var offset = r.offset, w = r.width, h = r.height, stride = r.stride, format = r.format;
        var least = minStride(w, format), s = stride === 0 ? least : stride, ch = (h + 1) >> 1, need;
        if (w <= 0 || h <= 0 || w > MAX_SIDE || h > MAX_SIDE || format < 0 || format > 7 || s < least)
            return fail(S.InvalidArgument, "bad picture: " + w + " x " + h + ", stride " + stride + ", format " + format);
        if (format === 4 || format === 5) need = s * h + s * ch;
        else if (format === 6) need = s * h + 2 * (s >> 1) * ch;
        else need = s * (h - 1) + least;
        if (r.rotation % 90 !== 0) return fail(S.InvalidArgument, "rotation must be 0, 90, 180 or 270");
        var size = Math.min(b.size, b.ab.byteLength) - offset;
        if (size < need) return fail(S.BufferTooSmall, "the picture needs " + need + " bytes, the buffer has " + size + " from the offset");
        return { bytes: new Uint8Array(b.ab, offset, need).slice(), width: w, height: h, stride: s, format: format, rotation: ((r.rotation % 360) + 360) % 360,
            mirrored: false, timestamp: 0 };
    }

    function pictureArguments(ab, size, timed) {
        var r = new Reader(ab, size), p = {};
        ["task", "offset", "width", "height", "stride", "format", "rotation"].forEach(function (k) { p[k] = r.s32(); });
        if (timed) p.timestamp = r.f64();
        return p;
    }

    function takeBuffer(offset) {
        var b = pending;
        pending = null;
        return b && b.ab instanceof ArrayBuffer && offset >= 0 && offset <= Math.min(b.size, b.ab.byteLength) ? b : null;
    }

    function keep(t, p, out) {
        out.handle = nextHandle++;
        out.task = t.handle;
        out.task_type = t.type;
        ["width", "height", "rotation", "mirrored", "timestamp"].forEach(function (k) { out[k] = p[k]; });
        results[out.handle] = out;
        t.results.push(out.handle);
        while (t.results.length > RESULTS_PER_TASK) delete results[t.results.shift()];
        t.stats.processed++;
        t.stats.last_ms = out.inference_ms;
        t.totalMs += out.inference_ms;
        t.stats.average_ms = t.totalMs / t.stats.processed;
        return out.handle;
    }

    function describe(r) {
        return { task: r.task, result: r.handle, task_type: r.task_type, status: S.Ok, error_message: "", item_count: r.items.length,
            landmark_count: r.items.length ? r.items[0].landmarks.length / 5 : 0, mask_count: r.masks.length, has_category_mask: !!r.category_mask,
            mask_width: r.mask_width, mask_height: r.mask_height, image_width: r.width, image_height: r.height, rotation: r.rotation,
            mirrored: r.mirrored, timestamp: r.timestamp, inference_ms: r.inference_ms };
    }

    function failure(t, status, text, p) {
        return { task: t ? t.handle : 0, result: 0, task_type: t ? t.type : 0, status: status, error_message: text, item_count: 0, landmark_count: 0,
            mask_count: 0, has_category_mask: false, mask_width: 0, mask_height: 0, image_width: p ? p.width : 0, image_height: p ? p.height : 0,
            rotation: p ? p.rotation : 0, mirrored: p ? p.mirrored : false, timestamp: p ? p.timestamp : 0, inference_ms: 0 };
    }

    // Live: one frame is analysed at a time, the newest of the others waits
    function next(t) {
        if (t.gone || t.current || !t.waiting) return;
        var p = t.current = t.waiting;
        t.waiting = null;
        // MediaPipe wants times that always go up, also when the clock of the frames changes
        var time = Math.trunc(p.timestamp) + t.timeOffset;
        if (time <= t.lastTime) {
            var up = t.lastTime + (t.lastTime - time > 1000 ? 33 : 1);
            t.timeOffset += up - time;
            time = up;
        }
        t.lastTime = time;
        if (t.worker) {
            t.worker.postMessage({ picture: p, time: time }, [p.bitmap || p.bytes.buffer]);
            return;
        }
        setTimeout(function () {
            if (t.gone) return;
            var r = null, error = "";
            try { r = t.engine.run(p, time); } catch (x) { error = String(x && x.message || x); }
            finished(t, error, r);
        }, 0);
    }

    function finished(t, error, r) {
        var p = t.current;
        t.current = null;
        if (t.gone) return;
        if (r) keep(t, p, r); else t.stats.failed++;
        call(t.listener, CODEC_RESULT_INFO, writeResultInfo, r ? describe(r) : failure(t, S.InferenceFailed, error, p));
        next(t);
    }

    // ---- GMCamera: every game frame, the newest picture of the camera for a task that has nothing to do ------------------
    function cameraOpen(camera) {
        var c = global.GMCameraFrames;
        return !!c && c.openCameras().indexOf(camera) >= 0;
    }

    function feedFromCameras() {
        Object.keys(tasks).forEach(function (k) {
            var t = tasks[k], camera = t.camera;
            if (!camera || !t.ready || t.current || t.grabbing) return;
            if (!cameraOpen(camera)) {
                t.camera = 0;
                call(t.listener, CODEC_RESULT_INFO, writeResultInfo, failure(t, S.CameraNotFound, "the camera was closed", null));
                return;
            }
            var f = global.GMCameraFrames.latest(camera, t.cameraFrame);
            if (!f) return;
            t.cameraFrame = f.id;
            t.grabbing = true;
            var p = { width: f.width, height: f.height, rotation: f.rotation, mirrored: !!f.mirrored, timestamp: f.timestamp };
            // large pictures at half size: the models look at 128 to 320 pixels
            var half = f.width > 1280 || f.height > 1280 ? { resizeWidth: f.width >> 1, resizeHeight: f.height >> 1 } : undefined;
            (half ? createImageBitmap(f.source, half) : createImageBitmap(f.source)).then(function (bitmap) {
                t.grabbing = false;
                if (t.gone || t.camera !== camera || t.current) { bitmap.close(); return; }
                p.bitmap = bitmap;
                t.stats.submitted++;
                t.waiting = p;
                next(t);
            }, function () { t.grabbing = false; });
        });
    }

    // ---- results out --------------------------------------------------------------------------------------------------
    var DATA = ["landmarks", "world", "", "transform", "box", "keypoints"], KINDS = ["handedness", "gestures", "objects", "blendshapes"];

    // An array of numbers, or a status
    function floatsOf(r, data, index) {
        if (!(data >= 0 && data < DATA.length)) return fail(S.InvalidArgument, "data must be a MediaPipeData value");
        if (!(index >= 0 && index < r.items.length)) return fail(S.OutOfRange, "the result has " + r.items.length + " items, not number " + index);
        var it = r.items[index], v = data === 2 ? it.blendshapes.map(function (c) { return c.score; }) : it[DATA[data]];
        return v.length ? v : fail(S.NoData, "the result has no data of that kind (is it switched on in the task's options?)");
    }

    function categoriesOf(r, kind, index) { return index >= 0 && index < r.items.length && KINDS[kind] ? r.items[index][KINDS[kind]] : null; }

    // ---- exported functions -------------------------------------------------------------------------------------------
    var X = {
        mediapipe_get_version: function () { return VERSION; },
        mediapipe_get_library_version: function () { return LIBRARY; },
        mediapipe_get_availability: availability,
        mediapipe_last_error: function () { return lastError; },

        __mediapipe_task_create: function (ab, size) {
            var r = new Reader(ab, size), type = r.s32(), path = r.str(), o = readOptions(type, r);
            return create(type, path, null, o, r.handle());
        },
        __mediapipe_task_create_from_buffer: function (ab, size) {
            var r = new Reader(ab, size), type = r.s32(), offset = r.s32(), bytes = r.s32(), o = readOptions(type, r), cb = r.handle();
            var b = takeBuffer(offset);
            if (!b || bytes <= 0 || offset + bytes > Math.min(b.size, b.ab.byteLength)) {
                release(cb);
                return fail(S.BufferTooSmall, "the offset and size do not fit in the buffer");
            }
            return create(type, "", b.ab.slice(offset, offset + bytes), o, cb);
        },
        __mediapipe_task_set_listener: function (ab, size) {
            var r = new Reader(ab, size), t = getTask(r.s32()), cb = r.handle();
            if (!t || t.options.mode !== LIVE) {
                release(cb);
                return t ? fail(S.WrongMode, "only Live tasks have a listener") : noTask();
            }
            release(t.listener);
            t.listener = cb;
            return ok();
        },
        mediapipe_task_clear_listener: function (h) {
            var t = getTask(h);
            if (!t) return noTask();
            release(t.listener);
            t.listener = null;
            return ok();
        },
        mediapipe_task_destroy: destroy,
        mediapipe_destroy_all: function () { Object.keys(tasks).forEach(destroy); return ok(); },
        mediapipe_task_is_valid: function (h) { return getTask(h) ? 1 : 0; },
        mediapipe_task_is_ready: function (h) { var t = getTask(h); return t && t.ready ? 1 : 0; },
        __mediapipe_task_get_stats: function (h, ab, size) {
            var t = getTask(h), s = t ? t.stats : { submitted: 0, processed: 0, dropped: 0, failed: 0, last_ms: 0, average_ms: 0 };
            return writeTo(new Writer().s32(s.submitted).s32(s.processed).s32(s.dropped).s32(s.failed).flag(t && (t.current || t.waiting))
                .f64(s.last_ms).f64(s.average_ms), ab, size);
        },
        mediapipe_task_label_count: function (h) { var t = getTask(h); return t ? t.labels.length : 0; },
        mediapipe_task_get_label: function (h, i) { var t = getTask(h); return t && t.labels[Number(i)] || ""; },

        __mediapipe_detect_buffer: function (ab, size) {
            var a = pictureArguments(ab, size, false), b = takeBuffer(a.offset), t = getTask(a.task);
            if (!b) return badOffset();
            if (!t) return noTask();
            if (t.options.mode === LIVE) return fail(S.WrongMode, "this is a Live task: use submit");
            if (!t.ready) return fail(S.NotReady, "the task is still loading, or its model failed to load");
            var p = takePicture(b, a), r;
            if (typeof p === "number") return p;
            t.stats.submitted++;
            try { r = t.engine.run(p, 0); } catch (x) {
                t.stats.failed++;
                return fail(S.InferenceFailed, "the analysis failed: " + (x && x.message || x));
            }
            return ok(keep(t, p, r));
        },
        __mediapipe_submit_buffer: function (ab, size) {
            var a = pictureArguments(ab, size, true), b = takeBuffer(a.offset), t = getTask(a.task);
            if (!b) return badOffset();
            if (!t) return noTask();
            if (t.options.mode !== LIVE) return fail(S.WrongMode, "this is an Image task: use detect");
            if (!t.ready) return fail(S.NotReady, "the task is still loading, or its model failed to load");
            if (!(a.timestamp >= 0 && a.timestamp < 9e15)) return fail(S.InvalidArgument, "timestamp must be a time in ms, 0 or more");
            var p = takePicture(b, a);
            if (typeof p === "number") return p;
            p.timestamp = a.timestamp;
            t.stats.submitted++;
            if (t.waiting) t.stats.dropped++;
            t.waiting = p;
            next(t);
            return ok();
        },
        mediapipe_task_set_camera: function (h, camera) {
            var t = getTask(h);
            camera = Number(camera);
            if (!t) return noTask();
            if (t.options.mode !== LIVE) return fail(S.WrongMode, "only Live tasks can read a camera");
            if (!(camera >= 0)) return fail(S.InvalidArgument, "not a camera handle");
            if (camera > 0 && !global.GMCameraFrames) return fail(S.CameraNotFound, "the GMCamera extension is not in this game");
            if (camera > 0 && !cameraOpen(camera)) return fail(S.CameraNotFound, "that camera is not open");
            t.camera = camera;
            t.cameraFrame = 0;
            return ok();
        },
        mediapipe_task_get_camera: function (h) { var t = getTask(h); return t ? t.camera : 0; },

        mediapipe_result_is_valid: function (h) { return getResult(h) ? 1 : 0; },
        mediapipe_result_free: function (h) {
            var r = getResult(h);
            if (!r) return noResult();
            var t = tasks[r.task];
            if (t) t.results.splice(t.results.indexOf(r.handle), 1);
            delete results[r.handle];
            return ok();
        },
        __mediapipe_result_get_info: function (h, ab, size) {
            var r = getResult(h), i;
            if (r) { ok(); i = describe(r); } else { noResult(); i = failure(null, S.InvalidHandle, lastError, null); }
            return writeTo(writeResultInfo(new Writer(), i), ab, size);
        },
        mediapipe_result_data_count: function (h, data, index) {
            var r = getResult(h);
            if (!r) return noResult();
            var v = floatsOf(r, Number(data), Number(index));
            return typeof v === "number" ? v : ok(v.length);
        },
        __mediapipe_result_read: function (ab, size) {
            var a = new Reader(ab, size), r = getResult(a.s32()), v = a.s32(), index = a.s32(), offset = a.s32();
            var queued = pending, b = takeBuffer(offset);
            if (!r) return noResult();
            v = floatsOf(r, v, index);
            if (typeof v === "number") return v;
            if (!b) return queued && offset >= 0 ? fail(S.BufferTooSmall, "the data takes " + v.length * 4 + " bytes from the offset") : badOffset();
            if (offset + v.length * 4 > Math.min(b.size, b.ab.byteLength)) return fail(S.BufferTooSmall, "the data takes " + v.length * 4 + " bytes from the offset");
            new Uint8Array(b.ab, offset, v.length * 4).set(new Uint8Array(new Float32Array(v).buffer));
            return ok(v.length);
        },
        mediapipe_result_category_count: function (h, kind, index) {
            var r = getResult(h);
            if (!r) return noResult();
            var c = categoriesOf(r, Number(kind), Number(index));
            return c ? ok(c.length) : fail(S.OutOfRange, "no such item or MediaPipeCategoryKind");
        },
        __mediapipe_result_get_category: function (ab, size, rab, rsize) {
            var a = new Reader(ab, size), r = getResult(a.s32()), kind = a.s32(), index = a.s32(), rank = a.s32();
            if (!r) noResult();
            var list = r && categoriesOf(r, kind, index), c = list && rank >= 0 && list[rank];
            var w = new Writer().flag(c).s32(c ? c.index : -1).f64(c ? c.score : 0).str(c ? c.name : "");
            return writeTo(w, rab, rsize);
        },
        __mediapipe_result_read_mask: function (ab, size) {
            var a = new Reader(ab, size), r = getResult(a.s32()), mask = a.s32(), format = a.s32(), offset = a.s32(), b = takeBuffer(offset), i;
            if (!r) return noResult();
            if (format < 0 || format > 2) return fail(S.InvalidArgument, "format must be a MediaPipeMaskFormat value");
            if (!r.masks.length && !r.category_mask) return fail(S.NoData, "the result has no masks");
            if (mask === -1 && !r.category_mask) return fail(S.NoData, "the task was not asked for a category mask");
            if (mask < -1 || mask >= r.masks.length) return fail(S.OutOfRange, "the result has " + r.masks.length + " masks");
            var m = mask === -1 ? r.category_mask : r.masks[mask], n = m.length, bytes = n * (format === 1 ? 1 : 4);
            if (!b) return badOffset();
            if (offset + bytes > Math.min(b.size, b.ab.byteLength)) return fail(S.BufferTooSmall, "the mask takes " + bytes + " bytes from the offset");
            var d = new Uint8ClampedArray(b.ab, offset, bytes), k = mask === -1 ? 1 : 255;
            if (format === 2) d.set(new Uint8Array(new Float32Array(m).buffer));
            else if (format === 1) for (i = 0; i < n; i++) d[i] = m[i] * k;
            else for (i = 0; i < n; i++) { d[i * 4] = d[i * 4 + 1] = d[i * 4 + 2] = 255; d[i * 4 + 3] = m[i] * k; }
            return ok(bytes);
        },

        __GMMediaPipe_queue_buffer: function (ab, size) { pending = { ab: ab, size: Number(size) }; return 0; },
        __GMMediaPipe_invocation_handler: function (ab, size) {
            feedFromCameras();
            if (!queue.length || !(ab instanceof ArrayBuffer)) return 0;
            var total = 3, o = 3, count = queue.length;
            queue.forEach(function (p) { total += p.length; });
            if (total > Math.min(Number(size), ab.byteLength)) return -total;
            var u = new Uint8Array(ab);
            u[0] = T_ARRAY; u[1] = count & 255; u[2] = count >> 8;
            queue.forEach(function (p) { u.set(p, o); o += p.length; });
            queue.length = 0;
            return total;
        }
    };

    Object.keys(X).forEach(function (k) {
        var name = k.indexOf("__") === 0 ? k.substring(2) : k;   // __mediapipe_detect_buffer -> __EXT_NATIVE__mediapipe_detect_buffer
        global["__EXT_NATIVE__" + name] = X[k];
    });
})(typeof window !== "undefined" ? window : this);
