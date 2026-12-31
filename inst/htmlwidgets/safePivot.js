/*
 * safePivot: the htmlwidgets binding. The parts are in lib/safePivot/:
 * values.js, aggregators.js, format.js and charts.js.
 */
HTMLWidgets.widget({
    name: "safePivot",
    type: "output",

    factory: function (el) {
        var lib = window.safePivotLib;
        var state = null; // what renderValue() last received
        var observer = null;

        function showError(message) {
            $(el).empty().append(
                $("<div/>").addClass("safePivot-error").attr("role", "alert").text(message));
        }

        // Filters as {variable: [text, ...]}.
        function cleanFilters(filters) {
            var out = {};
            if (filters && !Array.isArray(filters)) {
                Object.keys(filters).forEach(function (attr) {
                    out[attr] = lib.asArray(filters[attr]).map(lib.keyText);
                });
            }
            return out;
        }

        // The part of the PivotTable.js state that R needs.
        function cleanConfig(config) {
            return {
                rows: lib.asArray(config.rows),
                cols: lib.asArray(config.cols),
                vals: lib.asArray(config.vals),
                aggregatorName: config.aggregatorName || null,
                rendererName: config.rendererName || null,
                rowOrder: config.rowOrder || "key_a_to_z",
                colOrder: config.colOrder || "key_a_to_z",
                inclusions: cleanFilters(config.inclusions),
                exclusions: cleanFilters(config.exclusions)
            };
        }

        function setFontSizes(x) {
            ["ui", "pill", "table", "badge"].forEach(function (part) {
                el.style.setProperty(
                    "--safePivot-" + part + "-font-size", x[part + "_font_size"] + "px");
            });
        }

        // A small label with the data type, inside each variable pill.
        function addTypeBadges(x) {
            if (!x.show_type_badges)
                return;

            $(el).find("table.pvtUi .pvtAxisContainer li span.pvtAttr").each(function () {
                var pill = $(this);
                var info = x.variable_types[pill.data("attrName")];
                if (!info)
                    return;

                var title = "Data type: " + info.label;
                pill.find(".safePivot-type-badge").remove();
                $("<span/>")
                    .addClass("safePivot-type-badge safePivot-type-" + info.type)
                    .attr({ title: title, "aria-label": title })
                    .text(info.type)
                    .insertBefore(pill.children(".pvtTriangle").first());
            });
        }

        // After every change on screen, including the first drawing.
        function afterRefresh(x, config) {
            var renderer = config.rendererName;

            el.safePivotLastConfig = cleanConfig(config);

            $(el)
                .toggleClass("safePivot-plotly-mode", lib.isChart(renderer))
                .toggleClass("safePivot-table-mode", !lib.isChart(renderer))
                // Plain table, not a heatmap: hover and shaded totals.
                .toggleClass("safePivot-table-renderer", renderer === "Table");

            // PivotTable.js finishes its own elements after this callback.
            setTimeout(function () {
                addTypeBadges(x);
                if (renderer === "Table") {
                    lib.formatCells(el, x, x.aggregator_info.filter(function (spec) {
                        return spec.name === config.aggregatorName;
                    })[0]);
                }
                lib.resizeCharts(el, x);
            }, 0);

            if (HTMLWidgets.shinyMode && window.Shiny && el.id) {
                Shiny.setInputValue(el.id + "_config", el.safePivotLastConfig, {
                    priority: "event"
                });
            }
        }

        function draw(x) {
            var data = lib.readData(x.data);
            var tables = $.pivotUtilities.renderers;
            var charts = lib.chartRenderers(el, x);
            var renderers = {};
            var aggregators = {};
            var sorters = {};

            x.allowed_renderers.forEach(function (name) {
                renderers[name] = charts[name] || tables[name];
            });
            x.aggregator_info.forEach(function (spec) {
                aggregators[spec.name] = lib.makeAggregator(spec, data.columns, x.numeric_digits);
            });
            Object.keys(data.columns).forEach(function (attr) {
                sorters[attr] = data.columns[attr].compare;
            });

            $(el).empty().pivotUI(data.records, {
                rows: lib.asArray(x.rows),
                cols: lib.asArray(x.cols),
                vals: lib.asArray(x.vals),
                aggregatorName: x.aggregator,
                rendererName: x.renderer,
                aggregators: aggregators,
                renderers: renderers,
                sorters: sorters,
                rendererOptions: {
                    table: { rowTotals: x.show_row_totals, colTotals: x.show_col_totals },
                    heatmap: { colorScaleGenerator: lib.heatmapScale(x.heatmap_colours) }
                },
                inclusions: cleanFilters(x.inclusions),
                exclusions: cleanFilters(x.exclusions),
                unusedAttrsVertical: x.unused_attrs_vertical,
                onRefresh: function (config) { afterRefresh(x, config); }
            }, true);
        }

        function watchSize() {
            var timer = null;

            if (observer || !window.ResizeObserver)
                return;
            observer = new ResizeObserver(function () {
                clearTimeout(timer);
                timer = setTimeout(function () {
                    if (state) lib.resizeCharts(el, state);
                }, 80);
            });
            observer.observe(el);
        }

        return {
            renderValue: function (x) {
                state = x;
                $(el).addClass("safePivot-wrapper");
                setFontSizes(x);

                try {
                    draw(x);
                } catch (e) {
                    showError("safePivot could not draw the table: " + (e && e.message ? e.message : e));
                    if (window.console) console.error(e);
                    return;
                }
                watchSize();
            },

            // The height given here is that of the whole widget; charts only
            // follow its width.
            resize: function () {
                if (state) lib.resizeCharts(el, state);
            }
        };
    }
});
