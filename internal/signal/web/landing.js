// SPDX-License-Identifier: GPL-3.0-only
// Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
// See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.

// The landing page ships before any download exists, so it asks the server
// which platforms are published and disables the rest instead of linking to a
// 404. The server keeps the download URLs; this file never hard-codes one.
(async function () {
  var cards = document.querySelectorAll('.card[data-platform]');
  var hint = document.getElementById('hint');
  var version = document.getElementById('version');

  function markUnavailable(card) {
    card.classList.add('unavailable');
    var link = card.querySelector('a');
    if (link) {
      link.removeAttribute('href');
      link.textContent = '暂未发布';
    }
  }

  try {
    var res = await fetch('/api/downloads', { headers: { Accept: 'application/json' } });
    if (!res.ok) throw new Error('status ' + res.status);
    var data = await res.json();
    var published = data.platforms || {};
    var missing = 0;
    cards.forEach(function (card) {
      var platform = card.getAttribute('data-platform');
      if (published[platform]) {
        var link = card.querySelector('a');
        if (link) link.href = '/download/' + platform;
      } else {
        markUnavailable(card);
        missing++;
      }
    });
    if (missing > 0 && hint) hint.hidden = false;
    if (version && data.version) version.textContent = data.version;
  } catch (err) {
    // A static server without the API still lets the page render; keep the
    // links as-is rather than hiding every platform.
    cards.forEach(function (card) {
      var platform = card.getAttribute('data-platform');
      var link = card.querySelector('a');
      if (link) link.href = '/download/' + platform;
    });
  }
})();
