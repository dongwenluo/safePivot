/*
 * safePivot: format.js
 *
 * How values look: number formats, heatmap colours, conditional formatting.
 */
(function () {
    "use strict";

    var lib = (window.safePivotLib = window.safePivotLib || {});

    lib.isNumber = function (x) {
        return typeof x === "number" && isFinite(x);
    };

    // Text of an aggregated value; `spec` is a row of the aggregator table.
    lib.formatValue = function (x, spec, digits) {
        if (x === null || x === undefined)
            return "";
        if (spec.format === "text" || spec.format === "integer")
            return String(x);
        if (!lib.isNumber(x))
            return "";
        if (spec.format === "percent")
            return (spec.family === "fraction" ? 100 * x : x).toFixed(1) + "%";
        return x.toFixed(digits);
    };

    lib.range = function (values) {
        var min = Infinity, max = -Infinity;
        values.forEach(function (v) {
            if (v < min) min = v;
            if (v > max) max = v;
        });
        return { min: min, max: max };
    };

    function rgb(hex) {
        return [1, 3, 5].map(function (i) {
            return parseInt(hex.slice(i, i + 2), 16);
        });
    }

    function mix(a, b, t) {
        return "rgb(" + a.map(function (x, i) {
            return Math.round(x + (b[i] - x) * t);
        }).join(",") + ")";
    }

    // Colour scale generator for the PivotTable.js heatmaps, from the low,
    // middle and high colour of the palette.
    lib.heatmapScale = function (palette) {
        var colours = palette.map(rgb);

        return function (values) {
            var r = lib.range(values.map(Number).filter(isFinite));

            return function (x) {
                if (!(r.max > r.min))
                    return "#ffffff";
                var t = 2 * (Number(x) - r.min) / (r.max - r.min);
                return t <= 1
                    ? mix(colours[0], colours[1], t)
                    : mix(colours[1], colours[2], t - 1);
            };
        };
    };

    var cellClasses = ["high", "low", "empty", "zero"].map(function (x) {
        return "safePivot-cell-" + x;
    }).join(" ");

    // Mark cells of a plain table. Reads the value of a cell, not its rounded
    // text, and leaves totals alone: they are on another scale.
    lib.formatCells = function (el, x, spec) {
        var cells = $(el).find("table.pvtTable td.pvtVal");
        var mode = x.conditional_format === false ? "none" : x.conditional_format_mode;

        cells.removeClass(cellClasses);
        if (mode === "none")
            return;

        var quality = mode === "data_quality" || mode === "both";
        var highLow = mode === "value" || mode === "both";
        var isText = spec && spec.format === "text";

        var values = cells.map(function () {
            var v = this.getAttribute("data-value");
            // jQuery drops null from map(): wrap each value.
            return { value: v === null || v === "null" || v === "" ? null : isText ? v : Number(v) };
        }).get();

        var r = lib.range(values.map(function (v) { return v.value; }).filter(lib.isNumber));

        cells.each(function (i) {
            var v = values[i].value;
            var name = null;

            if (v === null) {
                name = "empty";
            } else if (!isText) {
                var t = (v - r.min) / (r.max - r.min);
                if (quality && v === 0) name = "zero";
                else if (highLow && t >= x.high_threshold) name = "high";
                else if (highLow && t <= x.low_threshold) name = "low";
            }
            if (name)
                $(this).addClass("safePivot-cell-" + name);
        });
    };
})();
