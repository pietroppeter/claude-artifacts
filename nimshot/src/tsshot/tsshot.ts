// tsshot: Bloodshot films in TypeScript. Every call goes to nimshot (Nim) through tsbridge.
declare const __nf: any // the natives tsbridge.nim installs

export const W = 960
export const H = 540

/** A colour: "#rrggbb", or "#rrggbbaa" with alpha. */
export type Color = `#${string}`
export type Face = "regular" | "medium" | "bold" | "mono"
export interface Label { readonly id: number }
export interface Box { x: number; y: number; w: number; h: number }
export interface Paint { fill: Color; alpha?: number; radius?: number }

/** A rounded rectangle. `key` gives it an identity across frames ("cell", 3). */
export function panel(key: [string, number], box: Box, paint: Paint): void {
  __nf.panel(key[0], key[1], box.x, box.y, box.w, box.h, paint.fill, paint.alpha ?? 1, paint.radius ?? 0)
}

/** A round dot of radius r centred on (x, y). */
export function disc(key: [string, number], x: number, y: number, r: number, paint: Paint): void {
  panel(key, { x: x - r, y: y - r, w: 2 * r, h: 2 * r }, { ...paint, radius: r })
}

/** Declare a line of text before the first frame, so Bloodshot can measure it in the real font. */
export function label(text: string, size: number, face: Face = "regular"): Label {
  return { id: __nf.label(text, size, face) }
}
export const labelWidth = (l: Label): number => __nf.labelWidth(l.id)

export function text(name: string, l: Label, at: { x: number; y: number; center?: boolean }, paint: Paint): void {
  __nf.text(name, l.id, at.x, at.y, paint.fill, paint.alpha ?? 1, at.center ?? false)
}

// Colour and time, computed in Nim.
export const mix = (a: Color, b: Color, u: number): Color => __nf.mix(a, b, u)
export const ramp = (t: number, start: number, dur: number): number => __nf.ramp(t, start, dur)
export const easeOut = (u: number): number => __nf.easeOut(u)
export const easeOutCubic = (u: number): number => __nf.easeOutCubic(u)
export const easeInOut = (u: number): number => __nf.easeInOut(u)
export const flash = (t: number, at: number, decay: number): number => __nf.flash(t, at, decay)
export const rnd = (i: number, k: number): number => __nf.rnd(i, k)
export const beat = (n: number, bpm = 120): number => (n * 60) / bpm

// Sound cues, synthesized by Bloodshot.
export const chime = (at: number, freq: number, o: { durMs?: number; pan?: number; gain?: number } = {}) =>
  __nf.chime(at, freq, o.durMs ?? 900, o.pan ?? 0, o.gain ?? 0.1)
export const riser = (hit: number, o: { lead?: number; db?: number } = {}) => __nf.riser(hit, o.lead ?? 0.6, o.db ?? -30)
export const tick = (at: number, freq: number, o: { pan?: number; db?: number } = {}) =>
  __nf.tick(at, freq, o.pan ?? 0, o.db ?? -14)

/** Register the film: its length in seconds and the function that draws one instant. */
export function film(seconds: number, draw: (t: number) => void): void {
  __nf.film(seconds, draw)
}
