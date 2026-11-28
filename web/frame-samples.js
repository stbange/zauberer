/* MIT. Collect frame intervals on the device running the game. */

const sampleCount = 120;
const warmupCount = 12;
const milliseconds = value => Number(value.toFixed(2));

function frameSampler(readView, onComplete) {
    let place, mode, previous, warmup = warmupCount;
    const samples = [];
    return (now, details) => {
        const view = readView();
        if (now === null || !view || view.mode === "terrain" || place !== view.place || mode !== view.mode) {
            samples.length = 0;
            previous = undefined;
            warmup = warmupCount;
            place = view?.place;
            mode = view?.mode;
            if (now === null || !view || mode === "terrain") return false;
        }
        if (warmup > 0) warmup--;
        else samples.push(now - previous);
        previous = now;
        if (samples.length < sampleCount) return false;
        const sorted = [...samples].sort((a, b) => a - b);
        const percentile = fraction => milliseconds(sorted[Math.ceil(fraction * sampleCount) - 1]);
        onComplete({place, mode, fire: view.fire, revision: view.revision, ...details(),
            frame_ms: {p50: percentile(.5), p95: percentile(.95), p99: percentile(.99)},
            intervals_ms: samples.map(milliseconds)});
        return true;
    };
}

export function installFrameCapture({controls, canvas, gl, isLive, readView, word, signal}) {
    const measure = controls.querySelector("#measure-frames");
    const download = controls.querySelector("#download-frames");
    const measurements = [];
    let flat = null;
    const add = measurement => {
        measurements.push(measurement);
        download.hidden = false;
    };
    function describeFlat() {
        const box = canvas.getBoundingClientRect();
        return {surface: "flat", raster: [gl.drawingBufferWidth, gl.drawingBufferHeight],
            viewport: [box.width, box.height], pixel_ratio: window.devicePixelRatio};
    }
    function tick(now) {
        if (isLive() && !window.ZaubererXR.immersive?.()) {
            if (!flat(document.hidden ? null : now, describeFlat)) {
                requestAnimationFrame(tick);
                return;
            }
        }
        flat = null;
        measure.disabled = false;
        measure.textContent = word("web.frames_measure");
    }
    measure.addEventListener("click", () => {
        if (!isLive() || window.ZaubererXR.immersive?.()) return;
        flat = frameSampler(readView, add);
        measure.disabled = true;
        measure.textContent = word("web.frames_measuring");
        requestAnimationFrame(tick);
    }, {signal});
    document.addEventListener("visibilitychange", () => flat?.(null), {signal});
    download.addEventListener("click", () => {
        const report = {schema: 1, url: location.origin + location.pathname, browser: navigator.userAgent, measurements};
        const data = new Blob([JSON.stringify(report, null, 2) + "\n"], {type: "application/json"});
        const link = document.createElement("a");
        link.href = URL.createObjectURL(data);
        link.download = "zauberer-frame-measurements.json";
        document.body.append(link);
        link.click();
        link.remove();
        setTimeout(() => URL.revokeObjectURL(link.href), 1000);
    }, {signal});
    controls.hidden = false;
    return {
        immersive(session, layer, floor) {
            const take = frameSampler(readView, add);
            return (now, views, height) => take(now, () => ({surface: "immersive", reference_space: floor ? "local-floor" : "local",
                eyes: views.map(({v, viewport}) => ({eye: v.eye, raster: [viewport.width, viewport.height]})),
                raster: [layer.framebufferWidth, layer.framebufferHeight], refresh_hz: session.frameRate ?? null,
                eye_height_m: Number(height.toFixed(3))}));
        }
    };
}
