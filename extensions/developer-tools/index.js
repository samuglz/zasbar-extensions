import { list, detail, copy, action, random, t } from "zasbar";

const LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789";
const SYMBOLS = "!#$%&*+-=?@_";

// Al azar y sin que unos caracteres salgan más que otros: se descarta lo que sobra de 256.
function characters(alphabet, length) {
  const limit = 256 - (256 % alphabet.length);
  let out = "";
  while (out.length < length) {
    for (const byte of random(length * 2)) {
      if (byte < limit && out.length < length) out += alphabet[byte % alphabet.length];
    }
  }
  return out;
}

// La longitud escrita, entre 8 y 128; sin ella, 20.
export function password(query) {
  const length = Math.min(Math.max(parseInt(query, 10) || 20, 8), 128);
  const row = (alphabet, detail) => {
    const value = characters(alphabet, length);
    return { title: value, detail, actions: [copy(value, { secret: true }), action(t("New ones"), () => {})] };
  };
  return list([
    row(LETTERS + SYMBOLS, t("{length} characters with symbols", { length })),
    row(LETTERS, t("{length} characters, letters and digits", { length })),
  ]);
}

// Versión 4: todo al azar menos los bits que dicen cuál es.
function uuid4() {
  const b = random(16);
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  const hex = b.map(n => n.toString(16).padStart(2, "0")).join("");
  return [hex.slice(0, 8), hex.slice(8, 12), hex.slice(12, 16), hex.slice(16, 20), hex.slice(20)].join("-");
}

// Versión 7: los milisegundos delante, así que ordenan por fecha.
function uuid7() {
  const time = Date.now().toString(16).padStart(12, "0");
  const value = uuid4();
  return time.slice(0, 8) + "-" + time.slice(8) + "-7" + value.slice(15);
}

export function uuid() {
  const row = (value, detail) => ({ title: value, detail, actions: [copy(value), action(t("New ones"), () => {})] });
  return list([
    ...Array.from({ length: 3 }, () => row(uuid4(), t("Version 4, random"))),
    ...Array.from({ length: 3 }, () => row(uuid7(), t("Version 7, sorted by date"))),
  ]);
}

const DIGITS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

// El texto en bytes UTF-8: aquí no hay TextEncoder.
const utf8 = text => [...encodeURIComponent(text).matchAll(/%(..)|(.)/g)].map(([, hex, one]) => (hex ? parseInt(hex, 16) : one.charCodeAt(0)));

// A Base64: tampoco hay btoa.
function encode(text) {
  const bytes = utf8(text);
  let out = "";
  for (let i = 0; i < bytes.length; i += 3) {
    const [a, b, c] = bytes.slice(i, i + 3);
    const n = (a << 16) | ((b ?? 0) << 8) | (c ?? 0);
    const chars = [18, 12, 6, 0].map(shift => DIGITS[(n >> shift) & 63]);
    if (b === undefined) chars[2] = "=";
    if (c === undefined) chars[3] = "=";
    out += chars.join("");
  }
  return out;
}

// Nada si no es Base64 de un texto.
function decode(code) {
  const clean = code.replace(/\s/g, "").replace(/-/g, "+").replace(/_/g, "/").replace(/=+$/, "");
  if (!clean || clean.length % 4 === 1 || [...clean].some(c => !DIGITS.includes(c))) return null;
  let bits = 0;
  let held = 0;
  let escaped = "";
  for (const c of clean) {
    held = ((held << 6) | DIGITS.indexOf(c)) & 0xffffff;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      escaped += "%" + ((held >> bits) & 255).toString(16).padStart(2, "0");
    }
  }
  try {
    return decodeURIComponent(escaped);
  } catch {
    return null;
  }
}

export function base64(query) {
  if (!query) return list([{ title: t("Type a text or a Base64 code") }]);
  const row = (value, detail) => ({ title: value, detail, actions: [copy(value)] });
  const decoded = decode(query);
  return list([
    ...(decoded ? [row(decoded, t("Decoded"))] : []),
    row(encode(query), t("Encoded")),
  ]);
}

const empty = text => list([{ title: text }]);
const row = (value, detail) => ({ title: value, detail, actions: [copy(value)] });

export function url(query) {
  if (!query) return empty(t("Type a text or an encoded address"));
  let decoded = null;
  try {
    decoded = decodeURIComponent(query);
  } catch {}
  return list([
    ...(decoded !== null && decoded !== query ? [row(decoded, t("Decoded"))] : []),
    row(encodeURIComponent(query), t("Encoded")),
  ]);
}

const pad = (n, size = 2) => String(n).padStart(size, "0");
const local = d => d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) + " " + pad(d.getHours()) + ":" + pad(d.getMinutes()) + ":" + pad(d.getSeconds());

export function jwt(query) {
  const token = query.replace(/^Bearer\s+/i, "").trim();
  if (!token) return empty(t("Paste a token"));
  let header, payload;
  try {
    const parts = token.split(".");
    if (parts.length !== 3) throw new Error();
    [header, payload] = parts.slice(0, 2).map(part => JSON.parse(decode(part)));
    if (!header || !payload) throw new Error();
  } catch {
    return empty(t("That is not a JWT"));
  }
  const block = value => "~~~json\n" + JSON.stringify(value, null, 2) + "\n~~~";
  const dates = [["iat", t("Issued")], ["nbf", t("Not before")], ["exp", t("Expires")]]
    .filter(([name]) => Number.isFinite(payload[name]))
    .map(([name, title]) => "- " + title + ": " + local(new Date(payload[name] * 1000)));
  if (Number.isFinite(payload.exp) && payload.exp * 1000 < Date.now()) dates.push("- **" + t("It has expired") + "**");
  return detail({
    title: "JWT",
    markdown: [t("The signature is not checked."), dates.join("\n"), "## " + t("Contents"), block(payload), "## " + t("Header"), block(header)].join("\n\n"),
    actions: [copy(JSON.stringify(payload, null, 2))],
  });
}

// SHA-1 y SHA-256 sobre el mismo relleno: bloques de 64 bytes con la longitud al final.
function words(text) {
  const bytes = utf8(text);
  const length = bytes.length * 8;
  bytes.push(0x80);
  while (bytes.length % 64 !== 56) bytes.push(0);
  for (let i = 7; i >= 0; i--) bytes.push(Math.floor(length / 2 ** (8 * i)) & 255);
  const out = [];
  for (let i = 0; i < bytes.length; i += 4) out.push((bytes[i] << 24) | (bytes[i + 1] << 16) | (bytes[i + 2] << 8) | bytes[i + 3]);
  return out;
}

const rotate = (x, n) => (x << n) | (x >>> (32 - n));
const hex = state => state.map(n => (n >>> 0).toString(16).padStart(8, "0")).join("");

function sha1(text) {
  const data = words(text);
  const state = [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0];
  for (let at = 0; at < data.length; at += 16) {
    const w = data.slice(at, at + 16);
    for (let i = 16; i < 80; i++) w.push(rotate(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1));
    let [a, b, c, d, e] = state;
    for (let i = 0; i < 80; i++) {
      const f = i < 20 ? (b & c) | (~b & d) : i < 40 || i >= 60 ? b ^ c ^ d : (b & c) | (b & d) | (c & d);
      const k = [0x5a827999, 0x6ed9eba1, 0x8f1bbcdc, 0xca62c1d6][Math.floor(i / 20)];
      [a, b, c, d, e] = [(rotate(a, 5) + f + e + k + w[i]) | 0, a, rotate(b, 30), c, d];
    }
    [a, b, c, d, e].forEach((value, i) => (state[i] = (state[i] + value) | 0));
  }
  return hex(state);
}

// Las constantes de SHA-256 salen de las raíces de los primeros números primos.
const primes = [];
for (let n = 2; primes.length < 64; n++) if (primes.every(p => n % p)) primes.push(n);
const fraction = x => ((x % 1) * 2 ** 32) | 0;
const ROUND = primes.map(p => fraction(Math.cbrt(p)));
const START = primes.slice(0, 8).map(p => fraction(Math.sqrt(p)));

function sha256(text) {
  const data = words(text);
  const state = START.slice();
  for (let at = 0; at < data.length; at += 16) {
    const w = data.slice(at, at + 16);
    for (let i = 16; i < 64; i++) {
      const s0 = rotate(w[i - 15], 25) ^ rotate(w[i - 15], 14) ^ (w[i - 15] >>> 3);
      const s1 = rotate(w[i - 2], 15) ^ rotate(w[i - 2], 13) ^ (w[i - 2] >>> 10);
      w.push((w[i - 16] + s0 + w[i - 7] + s1) | 0);
    }
    let [a, b, c, d, e, f, g, h] = state;
    for (let i = 0; i < 64; i++) {
      const one = (h + (rotate(e, 26) ^ rotate(e, 21) ^ rotate(e, 7)) + ((e & f) ^ (~e & g)) + ROUND[i] + w[i]) | 0;
      const two = ((rotate(a, 30) ^ rotate(a, 19) ^ rotate(a, 10)) + ((a & b) ^ (a & c) ^ (b & c))) | 0;
      [a, b, c, d, e, f, g, h] = [(one + two) | 0, a, b, c, (d + one) | 0, e, f, g];
    }
    [a, b, c, d, e, f, g, h].forEach((value, i) => (state[i] = (state[i] + value) | 0));
  }
  return hex(state);
}

export function hash(query) {
  if (!query) return empty(t("Type a text"));
  return list([row(sha256(query), "SHA-256"), row(sha1(query), "SHA-1")]);
}

// Un número es un timestamp (en segundos o, si es muy grande, en milisegundos); si no, una fecha.
export function timestamp(query) {
  const typed = query.trim();
  const number = /^-?\d+$/.test(typed) ? Number(typed) : null;
  const date = new Date(!typed ? Date.now() : number === null ? typed.replace(" ", "T") : Math.abs(number) < 1e11 ? number * 1000 : number);
  if (Number.isNaN(date.getTime())) return empty(t("Type a timestamp or a date like 2027-01-31 18:00"));
  return list([
    row(String(Math.floor(date.getTime() / 1000)), t("Seconds")),
    row(String(date.getTime()), t("Milliseconds")),
    row(local(date), t("Local time")),
    row(date.toISOString(), "UTC, ISO 8601"),
  ]);
}

const LOREM = "lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor incididunt ut labore et dolore magna aliqua enim ad minim veniam quis nostrud exercitation ullamco laboris nisi aliquip ex ea commodo consequat duis aute irure in reprehenderit voluptate velit esse cillum eu fugiat nulla pariatur excepteur sint occaecat cupidatat non proident sunt culpa qui officia deserunt mollit anim id est laborum".split(" ");

// Los párrafos escritos, de 1 a 20; sin número, 3.
export function lorem(query) {
  const count = Math.min(Math.max(parseInt(query, 10) || 3, 1), 20);
  const between = (low, high) => low + Math.floor(Math.random() * (high - low + 1));
  const sentence = () => {
    const words = Array.from({ length: between(6, 14) }, () => LOREM[between(0, LOREM.length - 1)]).join(" ");
    return words[0].toUpperCase() + words.slice(1) + ".";
  };
  const paragraphs = Array.from({ length: count }, () => Array.from({ length: between(3, 6) }, sentence).join(" "));
  paragraphs[0] = "Lorem ipsum dolor sit amet. " + paragraphs[0];
  const text = paragraphs.join("\n\n");
  return detail({ title: "Lorem Ipsum", markdown: text, actions: [copy(text), action(t("New ones"), () => {})] });
}
