// Build the app's embedded database (characters.json) from EventHubs parsed moves.
// Usage: node scripts/build-data.js
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const dataRoot = path.join(ROOT, 'tools', 'data');
const parsedDir = path.join(dataRoot);
const scratchDir = dataRoot;

const roster = JSON.parse(fs.readFileSync(path.join(scratchDir, 'roster.json'), 'utf8').replace(/^\uFEFF/, ''));
const communityCombos = JSON.parse(fs.readFileSync(path.join(dataRoot, 'community-combos.json'), 'utf8'));

const BTN_LABEL = {
  button_1: '1',
  button_2: '2',
  button_3: '3',
  button_4: '4',
  button_block: 'BL',
  button_stance: 'ST',
  button_grab: 'GR',
  button_interact: 'INT',
};

const DIR_LABEL = {
  up: 'Up',
  down: 'Down',
  left: 'Left',
  right: 'Right',
  jump: 'Jump',
  hold_up: 'Hold Up',
  hold_down: 'Hold Down',
  hold_left: 'Hold Left',
  hold_right: 'Hold Right',
};

function cleanToken(t) {
  if (DIR_LABEL[t]) return DIR_LABEL[t];
  if (BTN_LABEL[t]) return BTN_LABEL[t];
  if (/^(down|left|right|up){2,}$/i.test(t)) {
    const parts = t.match(/down|left|right|up/gi).map(p => p.charAt(0).toUpperCase() + p.slice(1).toLowerCase());
    return parts.join(' ');
  }
  if (t === 'plus' || t === '+') return '+';
  if (t === 'or') return '/';
  return t.replace('button_', '').replace('.png', '').toUpperCase();
}

function cleanName(n) {
  return n
    .replace(/&#39;/g, "'")
    .replace(/&#x27;/g, "'")
    .replace(/&amp;/g, '&')
    .replace(/&quot;/g, '"')
    .replace(/\s+/g, ' ')
    .trim();
}

function buildSequence(tokens) {
  const parts = [];
  for (const t of tokens) {
    const label = cleanToken(t);
    if (label === '+' || label === '/' || label === 'PLUS' || label === 'OR') {
      if (parts.length) parts[parts.length - 1] += (label === '/' || label === 'OR') ? ' / ' : '+';
      continue;
    }
    if (/^Hold /.test(label)) {
      if (parts.length) parts[parts.length - 1] += '+';
      const dir = label.replace('Hold ', '');
      parts.push('~' + dir);
      continue;
    }
    if (parts.length && /^~/.test(parts[parts.length - 1])) {
      const hold = parts.pop().slice(1);
      parts.push(hold + '+' + label);
      continue;
    }
    parts.push(label);
  }
  return parts.join(' ');
}

function parsePosition(name) {
  const m = name.match(/\((Klose|Close|Mid|Far|Anywhere)\)/i);
  if (!m) return null;
  const p = m[1].toLowerCase();
  if (p === 'klose' || p === 'close') return 'Close';
  if (p === 'mid') return 'Mid';
  if (p === 'far') return 'Far';
  return 'Anywhere';
}

function normalizeWord(w) {
  if (!w) return w;
  return w.charAt(0).toUpperCase() + w.slice(1).toLowerCase();
}

function parseMoveName(name) {
  let cleaned = name
    .replace(/\((Klose|Close|Mid|Far|Anywhere)\)\s*/gi, '')
    .replace(/\((Fatality|Brutality|Friendship|Fatal Blow)\)\s*/gi, '')
    .replace(/\((Stage Fatality|Fatality)\)\s*/gi, '')
    .trim();
  return cleaned;
}

function difficultyFor(n) {
  if (n <= 6) return 'easy';
  if (n <= 10) return 'medium';
  return 'hard';
}

const chars = [];
for (const entry of roster) {
  const f = path.join(parsedDir, entry.slug + '.json');
  if (!fs.existsSync(f)) {
    console.error('missing parsed file', entry.slug);
    continue;
  }
  const parsed = JSON.parse(fs.readFileSync(f, 'utf8'));
  const cats = parsed.categories;

  // --- Fatalities: explicit fatality entries + stage fatality as fallback / extra
  const finishing = cats['Finishing Moves'] || [];
  const explicitFatalities = finishing.filter(m => /fatality/i.test(m.name) && !/stage fatality/i.test(m.name));
  // Some DLC characters list their second fatality without a "(Fatality)" suffix in the
  // source (e.g. Mileena's "Spinning Out Of Control (Mid)"); accept those when the entry
  // is a bare (position) finishing move that is not a brutality/friendship/fatal blow.
  const namedFatalities = finishing.filter(
    m => !/fatality/i.test(m.name) &&
         !/brutality|friendship|fatal blow/i.test(m.name) &&
         /\((Mid|Close|Klose|Far|Anywhere)\)/i.test(m.name)
  );
  const allNamed = [...explicitFatalities, ...namedFatalities];

  // EventHubs hides some finishing moves from the character page but still has a page
  // for them (slug ends in -fatality or is a known fatality name). Use the page's
  // meta description ("Name (Position) (Fatality), ..., <sequence> move for ...") so
  // every character gets both of its fatalities.
  const hiddenMeta = JSON.parse(fs.readFileSync(path.join(scratchDir, 'missing-meta.json'), 'utf8'));
  const knownNames = new Set(allNamed.map(m => parseMoveName(m.name).toLowerCase()));
  for (const [key, desc] of Object.entries(hiddenMeta)) {
    const [s, href] = key.split('|');
    if (s !== entry.slug) continue;
    // Description text pattern:
    // "Name (Position) (Fatality), , , , <sequence> move for Character"
    const full = desc.slice(0, desc.lastIndexOf(' move for '));
    let head = full.split(',')[0].trim();
    const posRe = /\((?:Mid|Close|Klose|Far|Anywhere)\)\s*(?:\(Fatality\))?/i;
    const pm = full.match(posRe);
    if (pm) head = full.slice(0, pm.index + pm[0].length).trim();
    if (!/fatality/i.test(head) && !posRe.test(head)) continue;
    const nm = parseMoveName(head);
    if (knownNames.has(nm.toLowerCase())) continue;
    const seqM = full.match(/,\s*([^,]+?)\s*$/);
    if (!seqM) continue;
    const seqWords = seqM[1].trim().split(/\s+/).map(w => {
      if (/^button$/i.test(w)) return 'BUTTON';
      // "downleft" / "leftdown" style concatenations occur in a few meta descriptions
      if (/^(down|left|right|up)(down|left|right|up)+$/i.test(w)) return w;
      return normalizeWord(w);
    });
    const merged = [];
    for (let k = 0; k < seqWords.length; k++) {
      const w = seqWords[k];
      if (w === 'BUTTON' && /^\d$/.test(seqWords[k + 1] || '')) { merged.push('button_' + seqWords[k + 1]); k++; continue; }
      if (/^(down|left|right|up){2,}$/i.test(w)) {
        for (const part of w.match(/down|left|right|up/gi)) merged.push(part.toLowerCase());
        continue;
      }
      merged.push(w.toLowerCase());
    }
    allNamed.push({ name: head, href, tokens: merged });
    knownNames.add(nm.toLowerCase());
  }
  const stageFatality = finishing.find(m => /stage fatality/i.test(m.name));

  let fatalityList = allNamed.map(m => ({
    name: parseMoveName(m.name),
    position: parsePosition(m.name) || 'Mid',
    sequence: buildSequence(m.tokens),
    tokens: m.tokens.map(cleanToken),
    type: 'fatality',
  }));
  // Sort fatalities alphabetically so the list order is stable.
  fatalityList.sort((a, b) => a.name.localeCompare(b.name));
  if (stageFatality) {
    fatalityList.push({
      name: 'Stage Fatality',
      position: parsePosition(stageFatality.name) || 'Close',
      sequence: buildSequence(stageFatality.tokens),
      tokens: stageFatality.tokens.map(cleanToken),
      type: 'stage',
    });
  }

  // --- Combos from Kombo Attacks
  const kombo = cats['Kombo Attacks'] || [];
  const combos = kombo.map(m => {
    const seq = buildSequence(m.tokens);
    // '+' joins simultaneous inputs; it is notation, not a separate input.
    const n = m.tokens.filter(t => t !== 'plus' && t !== '+').length;
    return {
      name: cleanName(m.name),
      sequence: seq,
      buttons: n,
      difficulty: difficultyFor(n),
    };
  });
  for (const route of communityCombos[entry.slug] || []) {
    combos.push({
      name: route.name,
      sequence: route.sequence,
      buttons: route.buttons,
      difficulty: route.difficulty || difficultyFor(route.buttons),
      damage: route.damage,
      meter: route.meter,
      position: route.position,
      source: route.source,
    });
  }
  combos.sort((a, b) => a.buttons - b.buttons);

  chars.push({
    id: entry.slug,
    name: cleanName(entry.name),
    image: entry.img,
    combos,
    fatalities: fatalityList,
  });
}

chars.sort((a, b) => a.name.localeCompare(b.name));

const out = {
  game: 'Mortal Kombat 11',
  characters: chars,
};

const outPath = path.join(ROOT, 'MortalKombat11Guide', 'Resources', 'characters.json');
fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, JSON.stringify(out, null, 2));
console.log('wrote', outPath);
console.log('characters:', chars.length);
console.log('combos total:', chars.reduce((s, c) => s + c.combos.length, 0));
console.log('fatalities total:', chars.reduce((s, c) => s + c.fatalities.length, 0));
console.log('no fatality:', chars.filter(c => !c.fatalities.length).map(c => c.name).join(', '));
