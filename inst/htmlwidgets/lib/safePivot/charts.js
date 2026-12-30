/*
 * safePivot: charts.js
 *
 * The Plotly charts. The traces follow the Plotly renderers of PivotTable.js
 * 2.23.0 (Copyright 2012-2013 Nicolas Kruchten, Datacratic, other
 * contributors; MIT licence).
 *
 * The layout is built once: safePivot's defaults, then the titles of the
 * chart, then the user's `plotly_layout`, which always wins.
 */
(function () {
    "use strict";

    var lib = (window.safePivotLib = window.safePivotLib || {});

    var charts = {
        "Bar Chart": { type: "bar", barmode: "group" },
        "Stacked Bar Chart": { type: "bar", barmode: "relative" },
        "Horizontal Bar Chart": { type: "bar", barmode: "group", flip: true },
        "Horizontal Stacked Bar Chart": { type: "bar", barmode: "relative", flip: true },
        "Line Chart": { type: "scatter" },
        "Area Chart": { type: "scatter", stackgroup: 1 },
        "Scatter Chart": { points: true },
        "Multiple Pie Chart": { type: "pie", flip: true }
    };

    lib.isChart = function (name) {
        return Object.prototype.hasOwnProperty.call(charts, name);
    };

    function label(key) {
        return key.map(lib.keyText).join("-");
    }

    // R users write title = "text"; Plotly wants title = {text: "text"}.
    function normalizeTitles(layout) {
        var out = $.extend(true, {}, layout);

        function fix(owner) {
            if (owner && (typeof owner.title === "string" || typeof owner.title === "number"))
                owner.title = { text: String(owner.title) };
        }
        fix(out);
        fix(out.legend);
        Object.keys(out).forEach(function (key) {
            if (/^[xy]axis\d*$/.test(key))
                fix(out[key]);
        });
        return out;
    }

    // Free width right of the variable areas. The renderer cell grows with
    // the chart, so measure from its left edge to the widget's right edge.
    function chartSize(el, x) {
        var cell = $(el).find("td.pvtRendererArea").get(0);
        var left = cell
            ? cell.getBoundingClientRect().left - el.getBoundingClientRect().left
            : 0;
        var free = (el.clientWidth || 900) - left - 24;

        return {
            width: Math.max(320, Math.floor(Math.min(free, x.plot_max_width))),
            height: Math.max(x.plot_min_height, Math.floor(x.plot_default_height))
        };
    }

    function measureName(pivotData) {
        var name = pivotData.aggregatorName;
        return pivotData.valAttrs.length ? name + "(" + pivotData.valAttrs.join(", ") + ")" : name;
    }

    // Numbers and dates get a continuous axis; other groups keep their order.
    function axisType(attrs, x) {
        var info = attrs.length === 1 ? (x.variable_types || {})[attrs[0]] : null;
        var continuous = info && ["num", "int", "date", "time"].indexOf(info.type) >= 0;
        return continuous ? "-" : "category";
    }

    function makeLayout(el, x, chart, pivotData) {
        var measure = measureName(pivotData);
        var rows = pivotData.rowAttrs;
        var cols = pivotData.colAttrs;
        var title = measure +
            (cols.length ? " vs " + cols.join(" / ") : "") +
            (rows.length ? " by " + rows.join(" / ") : "");

        function axis(text, type) {
            return {
                automargin: true,
                type: type,
                title: { text: text, standoff: 18, font: { size: x.axis_title_size } },
                tickfont: { size: x.axis_tick_size }
            };
        }

        var layout = $.extend(chartSize(el, x), {
            autosize: false,
            hovermode: "closest",
            margin: { l: 90, r: 120, t: 70, b: 90 },
            paper_bgcolor: "white",
            plot_bgcolor: "white",
            font: {
                family: 'system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif',
                size: x.plot_font_size,
                color: "#374151"
            },
            title: {
                text: title, x: 0.5, xanchor: "center",
                font: { size: x.plot_title_size, color: "#374151" }
            },
            showlegend: !chart.points,
            legend: {
                orientation: "v", x: 1.02, y: 1, xanchor: "left", yanchor: "top",
                font: { size: x.legend_font_size }
            }
        });

        if (chart.barmode)
            layout.barmode = chart.barmode;

        if (chart.points) {
            layout.xaxis = axis(cols.join(" / "), axisType(cols, x));
            layout.yaxis = axis(rows.join(" / "), axisType(rows, x));
        } else if (chart.flip && chart.type === "bar") {
            layout.xaxis = axis(measure);
            layout.yaxis = axis(rows.join(" / "), axisType(rows, x));
        } else if (chart.type !== "pie") {
            layout.xaxis = axis(cols.join(" / "), axisType(cols, x));
            layout.yaxis = axis(measure);
        }

        return layout;
    }

    // One dot per cell that has a value.
    function pointTrace(pivotData, rowKeys, colKeys) {
        var trace = { x: [], y: [], text: [], type: "scatter", mode: "markers" };

        rowKeys.forEach(function (r) {
            colKeys.forEach(function (c) {
                var cell = pivotData.getAggregator(r, c);
                var v = cell.value();
                if (v !== null && v !== undefined) {
                    trace.x.push(label(c));
                    trace.y.push(label(r));
                    trace.text.push(cell.format(v));
                }
            });
        });
        return [trace];
    }

    function traces(chart, pivotData, layout) {
        function keys(x) { return x.length ? x : [[]]; }
        var rowKeys = keys(pivotData.getRowKeys());
        var colKeys = keys(pivotData.getColKeys());

        if (chart.points)
            return pointTrace(pivotData, rowKeys, colKeys);

        var series = chart.flip ? colKeys : rowKeys;
        var points = chart.flip ? rowKeys : colKeys;

        var out = series.map(function (s) {
            var values = points.map(function (p) {
                var v = pivotData.getAggregator(chart.flip ? p : s, chart.flip ? s : p).value();
                return lib.isNumber(v) ? v : null;
            });
            var names = points.map(function (p) { return label(p) || " "; });
            var trace = { name: label(s) || measureName(pivotData), type: chart.type };

            if (chart.type === "pie") {
                trace.values = values;
                trace.labels = names.length > 1 ? names : [measureName(pivotData)];
                trace.scalegroup = 1;
                trace.hoverinfo = "label+value";
                trace.textinfo = "none";
            } else {
                trace.x = chart.flip ? values : names;
                trace.y = chart.flip ? names : values;
                if (chart.flip) trace.orientation = "h";
                if (chart.stackgroup) trace.stackgroup = chart.stackgroup;
            }
            return trace;
        });

        if (chart.type === "pie") {
            var nCol = Math.ceil(Math.sqrt(out.length));
            layout.grid = { columns: nCol, rows: Math.ceil(out.length / nCol) };
            out.forEach(function (trace, i) {
                trace.domain = { row: Math.floor(i / nCol), column: i % nCol };
                if (out.length > 1)
                    trace.title = { text: trace.name };
            });
            if (points.length === 1)
                layout.showlegend = false;
        }
        return out;
    }

    // Renderers in the form PivotTable.js expects, for widget `el`.
    lib.chartRenderers = function (el, x) {
        var out = {};

        Object.keys(charts).forEach(function (name) {
            out[name] = function (pivotData) {
                var layout = makeLayout(el, x, charts[name], pivotData);
                var data = traces(charts[name], pivotData, layout);
                var config = $.extend(true, {
                    responsive: false,
                    displaylogo: false,
                    displayModeBar: true,
                    // Plotly 4 offers an upload to Plotly's cloud by default.
                    // The data stay here unless the user asks for the button.
                    showSendToCloud: false,
                    plotlyServerURL: "",
                    toImageButtonOptions: {
                        format: "png", filename: "safePivot_chart",
                        width: null, height: null, scale: 2 // null: as on screen
                    }
                }, x.plotly_config);

                // Plotly measures text, so it must draw inside the page.
                var box = $("<div>").appendTo(document.body);
                window.Plotly.newPlot(
                    box[0], data,
                    $.extend(true, layout, normalizeTitles(x.plotly_layout)),
                    config);
                return box.detach();
            };
        });
        return out;
    };

    // Fit the chart to the widget, unless the user fixed its size.
    lib.resizeCharts = function (el, x) {
        var user = x.plotly_layout || {};
        var size = chartSize(el, x);

        $(el).find(".js-plotly-plot").each(function () {
            var now = this.layout || {};
            var change = {};
            if (!user.width && now.width !== size.width) change.width = size.width;
            if (!user.height && now.height !== size.height) change.height = size.height;
            if (Object.keys(change).length)
                window.Plotly.relayout(this, change);
        });
    };
})();
