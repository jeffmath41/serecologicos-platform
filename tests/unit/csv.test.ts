import { describe, expect, it } from "vitest";
import { csvCell, toCsv } from "../../apps/web/src/server/audit/csv";

describe("CSV export", () => {
  it("neutralises spreadsheet formulas (T37)", () => {
    for (const evil of ["=HYPERLINK(\"http://x\")", "+1+1", "-2", "@SUM(A1)", "\tcmd", "\rcmd"]) {
      expect(csvCell(evil).startsWith("\"'")).toBe(true);
    }
  });
  it("quotes and escapes", () => {
    expect(csvCell('a "b", c')).toBe('"a ""b"", c"');
    expect(csvCell(null)).toBe("");
    expect(toCsv(["a"], [{ a: "x" }])).toBe('﻿"a"\r\n"x"\r\n');
  });
});
