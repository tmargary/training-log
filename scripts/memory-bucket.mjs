export function createMemoryBucket() {
  const entries = new Map();
  let sequence = 0;
  return {
    async get(key) {
      const entry = entries.get(key);
      if (!entry) return null;
      return {...entry,json:async () => JSON.parse(entry.text),text:async () => entry.text};
    },
    async head(key) { return entries.get(key) ?? null; },
    async put(key,text,{onlyIf} = {}) {
      const existing = entries.get(key);
      if (onlyIf instanceof Headers && onlyIf.get('If-None-Match') === '*' && existing) return null;
      if (onlyIf?.etagMatches && existing?.etag !== onlyIf.etagMatches) return null;
      const entry = {key,etag:String(++sequence),uploaded:new Date(),text};
      entries.set(key,entry);
      return entry;
    },
    async delete(key) { entries.delete(key); },
    async list({prefix, cursor, limit = 1000}) {
      const all = [...entries.values()].filter(item => item.key.startsWith(prefix))
        .sort((a,b) => a.key < b.key ? -1 : a.key > b.key ? 1 : 0);
      const offset = Number(cursor || 0);
      const next = offset + limit;
      return {
        objects:all.slice(offset,next).map(({key,etag,uploaded}) => ({key,etag,uploaded})),
        truncated:next < all.length,
        cursor:String(next),
      };
    },
  };
}
