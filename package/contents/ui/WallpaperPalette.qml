import QtQuick

// Samples the current wallpaper and derives two readable gradient colors.
// The start color is a soft tint of the wallpaper's dominant hue, the end
// color is a vivid accent of that hue. When the wallpaper has no usable
// colors (for example a video wallpaper) `valid` stays false and callers
// can fall back to their manual colors.
Item {
    id: root

    property url source
    property bool active: true
    property bool valid: false
    property color colorA: "#FFFFFF"
    property color colorB: "#4D96FF"

    implicitWidth: 0
    implicitHeight: 0

    Canvas {
        id: sampler
        width: 64
        height: 64
        visible: root.active
        opacity: 0
        contextType: "2d"

        property var pixels: null
        property bool sampled: false

        function reset() {
            sampled = false;
            pixels = null;
            root.valid = false;
        }

        function sample() {
            if (!root.active || root.source.toString() === "" || sampled) {
                return;
            }
            if (!isImageLoaded(root.source)) {
                return;
            }
            var ctx = getContext("2d");
            if (!ctx) {
                return;
            }
            ctx.clearRect(0, 0, width, height);
            ctx.drawImage(root.source, 0, 0, width, height);
            var image = ctx.getImageData(0, 0, width, height);
            if (!image || !image.data || image.data.length < 4) {
                return;
            }
            pixels = image.data;
            sampled = true;
            computePalette();
        }

        function computePalette() {
            var buckets = {};
            var total = 0;
            for (var i = 0; i < pixels.length; i += 4) {
                if (pixels[i + 3] < 200) {
                    continue;
                }
                var r = pixels[i];
                var g = pixels[i + 1];
                var b = pixels[i + 2];
                var key = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3);
                var bucket = buckets[key];
                if (!bucket) {
                    bucket = { r: 0, g: 0, b: 0, n: 0 };
                    buckets[key] = bucket;
                }
                bucket.r += r;
                bucket.g += g;
                bucket.b += b;
                bucket.n++;
                total++;
            }
            if (total === 0) {
                return;
            }

            // Average the hue of the chromatic pixels, weighting saturated
            // colors more heavily so pale backgrounds do not wash it out.
            var hueX = 0;
            var hueY = 0;
            var saturationWeight = 0;
            var chromatic = 0;
            for (var k in buckets) {
                var bucket = buckets[k];
                var cr = bucket.r / bucket.n;
                var cg = bucket.g / bucket.n;
                var cb = bucket.b / bucket.n;
                var hsv = rgbToHsv(cr, cg, cb);
                if (hsv.s < 0.08 || hsv.v < 0.06) {
                    continue;
                }
                var weight = bucket.n * hsv.s;
                var angle = hsv.h * Math.PI / 180;
                hueX += Math.cos(angle) * weight;
                hueY += Math.sin(angle) * weight;
                saturationWeight += weight;
                chromatic += bucket.n;
            }
            if (chromatic < total * 0.08 || saturationWeight <= 0) {
                return;
            }

            var baseHue = Math.atan2(hueY, hueX) * 180 / Math.PI;
            if (baseHue < 0) {
                baseHue += 360;
            }
            var averageSaturation = saturationWeight / chromatic;
            var startHue = (baseHue - 12 + 360) % 360;
            var endHue = (baseHue - 32 + 360) % 360;
            var startSaturation = Math.min(0.45, Math.max(0.25, averageSaturation * 1.5));

            colorA = hsvToColor(startHue, startSaturation, 0.99);
            colorB = hsvToColor(endHue, 0.95, 0.98);
            valid = true;
        }

        function rgbToHsv(r, g, b) {
            r /= 255;
            g /= 255;
            b /= 255;
            var max = Math.max(r, g, b);
            var min = Math.min(r, g, b);
            var delta = max - min;
            var h = 0;
            if (delta > 0) {
                if (max === r) {
                    h = ((g - b) / delta) % 6;
                } else if (max === g) {
                    h = (b - r) / delta + 2;
                } else {
                    h = (r - g) / delta + 4;
                }
                h *= 60;
                if (h < 0) {
                    h += 360;
                }
            }
            return { h: h, s: max === 0 ? 0 : delta / max, v: max };
        }

        function hsvToColor(h, s, v) {
            var c = v * s;
            var x = c * (1 - Math.abs((h / 60) % 2 - 1));
            var m = v - c;
            var r = 0;
            var g = 0;
            var b = 0;
            if (h < 60) {
                r = c;
                g = x;
            } else if (h < 120) {
                r = x;
                g = c;
            } else if (h < 180) {
                g = c;
                b = x;
            } else if (h < 240) {
                g = x;
                b = c;
            } else if (h < 300) {
                r = x;
                b = c;
            } else {
                r = c;
                b = x;
            }
            return Qt.rgba(r + m, g + m, b + m, 1);
        }

        onPaint: sample()
        onImageLoaded: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        Component.onCompleted: {
            if (root.source.toString() !== "") {
                loadImage(root.source, Qt.size(width, height));
                requestPaint();
            }
        }
    }

    onSourceChanged: {
        sampler.reset();
        if (source.toString() === "") {
            return;
        }
        sampler.loadImage(source, Qt.size(sampler.width, sampler.height));
        sampler.requestPaint();
    }
}
