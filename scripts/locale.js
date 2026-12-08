(() => {
  const storageKey = 'training.ui.language';
  const supported = new Set(['hy', 'en']);
  const attributes = ['aria-label', 'title', 'alt', 'placeholder'];
  const ignored = 'script,style,textarea,[translate="no"],option:not([value])';
  const original = new WeakMap();
  const escapePattern = value => value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  // Legacy screens still render Armenian source phrases before language selection.
  const legacyPhrases = Object.fromEntries(Object.values(UI_MESSAGES)
    .filter(({hy}) => !hy.includes('{'))
    .map(({hy,en}) => [hy,en]));
  Object.assign(legacyPhrases,ENGLISH);
  const keys = Object.keys(legacyPhrases).sort((a, b) => b.length - a.length);
  const wordKeys = keys.filter(key => /^[Ա-Ֆա-և]/.test(key));
  const otherKeys = keys.filter(key => !/^[Ա-Ֆա-և]/.test(key));
  const patterns = entries => entries.map(key =>
    escapePattern(key) + (/[Ա-Ֆա-և]$/.test(key) ? '(?![Ա-Ֆա-և])' : '')
  ).join('|');
  const phrases = new RegExp(
    '(' + patterns(otherKeys) + ')|(^|[^Ա-Ֆա-և])(' + patterns(wordKeys) + ')','g'
  );

  let language = 'en';
  try {
    const saved = localStorage.getItem(storageKey);
    if (supported.has(saved)) language = saved;
  } catch {}

  function translate(value) {
    if (!/[Ա-Ֆա-և։՝՞՛՜]/.test(value)) return value;
    return value.replace(phrases, (_, exact, prefix, word) =>
      exact ? legacyPhrases[exact] : prefix + legacyPhrases[word]
    )
      .replace(/։/g, '.').replace(/՝/g, ':').replace(/[՞՛՜]/g, '')
      .replace(/(\b\d+)(\s+)(set|workout)(?:\(s\)|s\b)/g,
        (_, count, space, unit) => count + space + unit + (Number(count) === 1 ? '' : 's'));
  }

  function localizeProperty(node, property) {
    const isText = property === 'nodeValue';
    const current = isText ? node.nodeValue : node.getAttribute(property);
    const saved = original.get(node)?.get(property);
    if (current == null) return;
    const source = saved?.translated === current ? saved.source : current;
    const replacement = language === 'en' ? translate(source) : source;
    if (replacement === current) return;
    if (!original.has(node)) original.set(node, new Map());
    original.get(node).set(property, {source, translated:replacement});
    if (isText) node.nodeValue = replacement;
    else node.setAttribute(property, replacement);
  }

  function localizeNode(node) {
    if (node.nodeType === Node.TEXT_NODE) {
      if (!node.parentElement?.closest(ignored)) localizeProperty(node, 'nodeValue');
    } else if (node.nodeType === Node.ELEMENT_NODE && !node.closest(ignored)) {
      for (const attribute of attributes) {
        if (node.hasAttribute(attribute)) localizeProperty(node, attribute);
      }
    }
  }

  function localizeTree(root) {
    localizeNode(root);
    if (root.nodeType !== Node.ELEMENT_NODE || root.closest(ignored)) return;
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT);
    while (walker.nextNode()) localizeNode(walker.currentNode);
  }

  function setLanguage(value) {
    if (!supported.has(value)) return;
    language = value;
    document.documentElement.lang = value;
    document.title = value === 'en' ? ENGLISH['Մարզման օրագիր'] : 'Մարզման օրագիր';
    try { localStorage.setItem(storageKey, value); } catch {}
    localizeTree(document.body);
  }

  function message(key, values = {}) {
    return UI_MESSAGES[key][language].replace(/\{([a-zA-Z]+)\}/g, (placeholder, name) =>
      Object.hasOwn(values,name) ? String(values[name]) : placeholder);
  }

  window.trainingLocale = {setLanguage, entries:[...new Map([
    ...Object.entries(ENGLISH),
    ...Object.values(EXERCISE_NAMES).map(({hy,en}) => [hy,en]),
    ...Object.values(UI_MESSAGES).map(({hy,en}) => [hy,en]),
  ])].sort(([a],[b]) => a.localeCompare(b,'hy')), message, text: value => language === 'en' ? translate(value) : value};
  setLanguage(language);
  const observer = new MutationObserver(records => {
    if (language !== 'en') return;
    for (const record of records) {
      if (!record.target.isConnected) continue;
      if (record.type === 'childList') {
        for (const node of record.addedNodes) {
          if (node.isConnected) localizeTree(node);
        }
      } else {
        localizeNode(record.target);
      }
    }
  });
  observer.observe(document.body, {subtree:true, childList:true, characterData:true, attributes:true, attributeFilter:attributes});
})();
