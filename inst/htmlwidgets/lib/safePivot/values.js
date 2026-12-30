/*
 * safePivot: values.js
 *
 * Turns the columns sent by R into records for PivotTable.js. R has already
 * decided which values are missing, which are numbers and in which order the
 * groups come (R/values.R); this file only looks these answers up.
 */
(function () {
    "use strict";

    var lib = (window.safePivotLib = window.safePivotLib || {});

    lib.asArray = function (x) {
        if (x === null || x === undefined || x === "")
            return [];
        return Array.isArray(x) ? x : [x];
    };

    // Text of a value as PivotTable.js uses it for keys and filters.
    lib.keyText = function (x) {
        return x === null || x === undefined ? "null" : String(x);
    };

    function numberColumn(col) {
        var values = col.values.slice();

        // JSON has no Inf: these come as text. They are values, not numbers.
        if (col.infinite) {
            col.infinite.at.forEach(function (i, k) {
                values[i] = col.infinite.text[k];
            });
        }

        // Keys arrive as numbers or as text (in the filter box).
        function size(x) {
            if (x === "Inf") return Infinity;
            if (x === "-Inf") return -Infinity;
            return x === null || x === "null" ? NaN : Number(x);
        }

        return {
            values: values,
            number: function (x) { return typeof x === "number" ? x : null; },
            missing: function (x) { return x === null || x === undefined; },
            compare: function (a, b) {
                var x = size(a), y = size(b);
                if (isNaN(x) || isNaN(y)) return isNaN(x) - isNaN(y);
                return x < y ? -1 : x > y ? 1 : 0;
            }
        };
    }

    function textColumn(col) {
        var place = new Map();
        var missing = new Set(col.missing);

        col.levels.forEach(function (level, i) {
            place.set(level, i);
        });

        function placeOf(x) {
            return place.has(x) ? place.get(x) : place.size; // NA comes last
        }

        return {
            values: col.codes.map(function (i) {
                return i === null ? null : col.levels[i];
            }),
            number: function (x) {
                var v = col.numbers && place.has(x) ? col.numbers[place.get(x)] : null;
                return v === undefined ? null : v;
            },
            missing: function (x) {
                return !place.has(x) || missing.has(place.get(x));
            },
            compare: function (a, b) { return placeOf(a) - placeOf(b); }
        };
    }

    // {records, columns}: `columns` holds number(), missing() and compare()
    // of each variable.
    lib.readData = function (data) {
        var columns = {};
        var records = [];
        var i;

        for (i = 0; i < data.n; i++)
            records.push({});

        lib.asArray(data.columns).forEach(function (col) {
            var c = (col.type === "number" ? numberColumn : textColumn)(col);
            for (i = 0; i < data.n; i++)
                records[i][col.name] = c.values[i];
            c.values = null;
            columns[col.name] = c;
        });

        return { records: records, columns: columns };
    };
})();
