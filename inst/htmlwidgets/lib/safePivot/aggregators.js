/*
 * safePivot: aggregators.js
 *
 * The aggregators, built from the table sent by R (R/aggregators.R explains
 * the fields). The same maths is in R/engine.R; the browser parity tests
 * compare the two.
 */
(function () {
    "use strict";

    var lib = (window.safePivotLib = window.safePivotLib || {});

    function sum(v) {
        var total = 0;
        for (var i = 0; i < v.length; i++)
            total += v[i];
        return total;
    }

    // Only the rounding error of terms that cancel? See R/engine.R.
    function isCancelled(total, size) {
        return Math.abs(total) <= 1e-12 * size;
    }

    function percent(num, den) {
        return den === null || den === 0 ? null : 100 * num / den;
    }

    // Quantile type 7, the default of R.
    function quantile(sorted, p) {
        var at = (sorted.length - 1) * p;
        var low = Math.floor(at);
        var a = sorted[low];
        var b = sorted[Math.min(low + 1, sorted.length - 1)];
        return a + (at - low) * (b - a);
    }

    function stat(name, v) {
        var n = v.length;
        if (n === 0)
            return null;
        if (name === "Sum")
            return sum(v);

        if (["Mean", "Variance", "SD", "SE", "CV %"].indexOf(name) >= 0) {
            var mean = sum(v) / n;
            mean += sum(v.map(function (x) { return x - mean; })) / n;
            if (name === "Mean")
                return mean;
            if (n < 2)
                return null;

            var variance = sum(v.map(function (x) { return (x - mean) * (x - mean); })) / (n - 1);
            if (name === "Variance")
                return variance;
            if (name === "SD")
                return Math.sqrt(variance);
            if (name === "SE")
                return Math.sqrt(variance / n);
            return isCancelled(mean * n, sum(v.map(Math.abs)))
                ? null
                : 100 * Math.sqrt(variance) / mean;
        }

        var sorted = v.slice().sort(function (a, b) { return a - b; });
        var first = sorted[0];
        var last = sorted[n - 1];

        switch (name) {
        case "Min": return first;
        case "Max": return last;
        case "Range": return last - first;
        case "Median": return quantile(sorted, 0.5);
        case "Q1": return quantile(sorted, 0.25);
        case "Q3": return quantile(sorted, 0.75);
        case "IQR": return quantile(sorted, 0.75) - quantile(sorted, 0.25);
        }
        return null;
    }

    // One PivotTable.js aggregator. `columns` comes from readData().
    lib.makeAggregator = function (spec, columns, digits) {
        var numInputs = spec.needs_value ? 1 : 0;

        var generator = function (attrs) {
            var attr = numInputs && attrs && attrs.length ? attrs[0] : null;
            var column = attr === null ? null : columns[attr];

            return function (data, rowKey, colKey) {
                // The row, column or grand total this cell belongs to.
                function scopeTotal() {
                    switch (spec.scope) {
                    case "row": return data.getAggregator(rowKey, []);
                    case "col": return data.getAggregator([], colKey);
                    default: return data.getAggregator([], []);
                    }
                }

                return {
                    n: { all: 0, missing: 0, non_missing: 0, numeric: 0, zero: 0, non_zero: 0 },
                    numbers: [],
                    sum: 0,
                    size: 0,
                    distinct: new Set(),
                    numInputs: numInputs,

                    push: function (record) {
                        this.n.all += 1;
                        if (!column)
                            return;

                        var x = record[attr];
                        if (column.missing(x)) {
                            this.n.missing += 1;
                            return;
                        }
                        this.n.non_missing += 1;
                        this.distinct.add(x);

                        var v = column.number(x);
                        if (v !== null) {
                            this.numbers.push(v);
                            this.sum += v;
                            this.size += Math.abs(v);
                            this.n.numeric += 1;
                            this.n[v === 0 ? "zero" : "non_zero"] += 1;
                        }
                    },

                    // Zero percentages are of the numbers, the others of all records.
                    base: function () {
                        return spec.measure === "zero" || spec.measure === "non_zero"
                            ? this.n.numeric
                            : this.n.all;
                    },

                    value: function () {
                        var total;

                        if (spec.needs_value && !column)
                            return null;

                        switch (spec.family) {
                        case "count":
                            return this.n.all;
                        case "count_unique":
                            return this.distinct.size;
                        case "list":
                            return Array.from(this.distinct).sort(column.compare).join(", ");
                        case "n":
                            return this.n[spec.measure];
                        case "percent":
                            // Missing is not zero: no numbers, no percentage.
                            if (this.base() === 0)
                                return null;
                            total = spec.scope === "cell" ? this : scopeTotal();
                            return percent(this.n[spec.measure], total.base());
                        case "fraction":
                            // A share from 0 to 1, shown as a percentage.
                            total = scopeTotal();
                            if (spec.measure === "count")
                                return this.n.all / total.n.all;
                            return this.n.numeric === 0 || isCancelled(total.sum, total.size)
                                ? null
                                : this.sum / total.sum;
                        default:
                            return stat(spec.name, this.numbers);
                        }
                    },

                    format: function (x) {
                        return lib.formatValue(x, spec, digits);
                    }
                };
            };
        };

        generator.numInputs = numInputs;
        return generator;
    };
})();
