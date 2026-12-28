const GLYPHS: Record<string, number> = {
  '¼': 1 / 4, '½': 1 / 2, '¾': 3 / 4, '⅓': 1 / 3, '⅔': 2 / 3, '⅛': 1 / 8, '⅜': 3 / 8, '⅝': 5 / 8, '⅞': 7 / 8,
};
const G = Object.keys(GLYPHS).join('');
const NUM = `(?:\\d+\\s+\\d+/\\d+|\\d+/\\d+|\\d+\\s?[${G}]|[${G}]|\\d{1,3}(?:,\\d{3})+|\\d+[.,]\\d+|\\d+)`;
const UNITS = 'kg|g|grams?|mg|ml|cl|dl|l|litres?|liters?|oz|ounces?|lbs?|pounds?|cups?|tbsps?|tablespoons?|tsps?|teaspoons?|pints?|fl oz';
const DECIMAL = /^\s*(?:kg|g|grams?|mg|ml|cl|dl|l|litres?|liters?)\b/i;

const LEAD = new RegExp(`^(\\s*(?:(?:about|around|approx\\.?|roughly|~)\\s*)?)(${NUM})(?:(\\s*(?:-|–|to)\\s*)(${NUM}))?`, 'i');
const SECOND = new RegExp(`^(\\s*(?:${UNITS})\\b\\.?\\s*(?:/\\s*|\\(\\s*(?:about\\s+)?))(${NUM})(?=\\s*(?:${UNITS})\\b)`, 'i');

function parse(s: string): number {
  const glyph = [...s].find((c) => c in GLYPHS);
  if (glyph) return (parseInt(s, 10) || 0) + GLYPHS[glyph];
  const f = s.match(/^(?:(\d+)\s+)?(\d+)\/(\d+)$/);
  if (f) return Number(f[1] ?? 0) + Number(f[2]) / Number(f[3]);
  if (/^\d{1,3}(,\d{3})+$/.test(s)) return Number(s.replace(/,/g, ''));
  return Number(s.replace(',', '.'));
}

function format(n: number, after: string): string {
  if (DECIMAL.test(after)) {
    const places = n >= 20 ? 0 : n >= 1 ? 1 : 2;
    return String(Number(n.toFixed(places)));
  }
  const whole = Math.floor(n + 0.02);
  const rest = n - whole;
  if (Math.abs(rest) <= 0.02) return String(whole);
  for (const [glyph, value] of Object.entries(GLYPHS)) {
    if (Math.abs(rest - value) <= 0.02) return `${whole || ''}${glyph}`;
  }
  return String(Number(n.toFixed(n < 1 ? 2 : 1)));
}

/** Scales the amount at the start of an ingredient line. Lines without one are left alone. */
export function scaleLine(line: string, factor: number): string {
  if (factor === 1) return line;
  const m = line.match(LEAD);
  // "00 flour" is a name, and "7-up" or "5th" is not an amount.
  if (!m || /^0\d/.test(m[2]) || /\/0+$/.test(m[2])) return line;
  let after = line.slice(m[0].length);
  if (/^(?:-[a-z]|st\b|nd\b|rd\b|th\b|%)/i.test(after)) return line;
  const lead = m[1] + format(parse(m[2]) * factor, after) + (m[4] ? m[3] + format(parse(m[4]) * factor, after) : '');
  // The same amount given twice: "200g/7oz", "2 cups (500 ml)".
  after = after.replace(SECOND, (whole, before: string, n: string) =>
    before + format(parse(n) * factor, after.slice(whole.length)));
  return lead + after;
}
