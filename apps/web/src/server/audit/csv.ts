/** CSV builder safe against spreadsheet formula injection (OWASP CSV injection guidance). */
const FORMULA_START = /^[=+\-@\t\r]/;

export function csvCell(value: unknown): string {
  if (value === null || value === undefined) return "";
  let text = typeof value === "string" ? value : JSON.stringify(value);
  if (FORMULA_START.test(text)) text = `'${text}`;
  return `"${text.replace(/"/g, '""')}"`;
}

export function toCsv(columns: readonly string[], rows: readonly Record<string, unknown>[]): string {
  const header = columns.map(csvCell).join(",");
  const body = rows.map((r) => columns.map((c) => csvCell(r[c])).join(","));
  // BOM so spreadsheet tools read UTF-8 (tildes, ñ) correctly.
  return `﻿${[header, ...body].join("\r\n")}\r\n`;
}
