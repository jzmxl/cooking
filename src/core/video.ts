export const MAX_SECONDS = 300;

export type Transcript =
  | { status: 'ok'; lines: { start: number; text: string }[] }
  /** 'none': no speech in it. The rest: there may be speech, but the phone couldn't turn it into text. */
  | { status: 'none' | 'unsupported' | 'denied' | 'failed' };

/** What Claude is given besides the numbered stills. */
export interface VideoNotes {
  /** When each still was taken, in seconds. Empty when there is only a caption. */
  times: number[];
  transcript: Transcript;
  caption: string | null;
}

export function stillTimes(seconds: number): number[] {
  const n = Math.min(30, Math.max(4, Math.ceil(seconds / 2)));
  return Array.from({ length: n }, (_, i) => Math.round(((i + 0.5) * seconds * 100) / n) / 100);
}

export const clock = (s: number) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;

/** Finds the first web link in pasted text; apps often share one with words around it. */
export function findLink(text: string): string | null {
  const m = text.match(/https?:\/\/[^\s<>"]+/i) ?? text.match(/(?:[a-z]+\.)?tiktok\.com\/[^\s<>"]+/i);
  if (!m) return null;
  try {
    return new URL(/^http/i.test(m[0]) ? m[0] : `https://${m[0]}`).href;
  } catch {
    return null;
  }
}

export const isTikTok = (link: string) => /^https?:\/\/([a-z]+\.)?tiktok\.com\//i.test(link);

/** The caption from TikTok's official lookup. Null if it doesn't give one. */
export async function tikTokCaption(link: string, get: typeof fetch, signal?: AbortSignal): Promise<string | null> {
  const lookUp = async (url: string) => {
    const r = await get(`https://www.tiktok.com/oembed?url=${encodeURIComponent(url)}`, { signal });
    if (!r.ok) return null;
    const { title } = (await r.json()) as { title?: unknown };
    return typeof title === 'string' && title.trim() ? title.trim() : null;
  };
  try {
    const caption = await lookUp(link);
    if (caption || /\/video\/\d+/.test(link)) return caption;
    // Shared links are often short ones that lead to the full address.
    const full = (await get(link, { signal })).url;
    return isTikTok(full) && full !== link ? await lookUp(full.split('?')[0]) : null;
  } catch {
    return null;
  }
}

export function speechNote(t: Transcript): string {
  switch (t.status) {
    case 'ok': return '';
    case 'none': return ' I didn’t hear any speech in it, so check the amounts.';
    case 'denied': return ' I couldn’t use the speech because speech recognition is turned off for this app in iPhone Settings, so check the amounts.';
    default: return ' This iPhone couldn’t turn the speech into text, so I worked from the pictures. Check the amounts.';
  }
}
