// Meta Pixel (Facebook / Instagram). Loaded only after the visitor accepts cookies (see consent.js).
// A file rather than inline code because the site's security policy blocks inline scripts.
(function () {
  // Only the live website is tracked: not 127.0.0.1, previews or other hosts.
  if (location.hostname !== 'www.crystalpools.in') return;
  if (window.fbq) return;
  !function (f, b, e, v, n, t, s) {
    if (f.fbq) return; n = f.fbq = function () {
      n.callMethod ? n.callMethod.apply(n, arguments) : n.queue.push(arguments);
    };
    if (!f._fbq) f._fbq = n; n.push = n; n.loaded = !0; n.version = '2.0';
    n.queue = []; t = b.createElement(e); t.async = !0;
    t.src = v; s = b.getElementsByTagName(e)[0];
    s.parentNode.insertBefore(t, s);
  }(window, document, 'script', 'https://connect.facebook.net/en_US/fbevents.js');
  window.fbq('init', '1681838573351925');
  window.fbq('track', 'PageView');

  // The website is a single-page app: moving between pages does not reload the page,
  // so record a PageView each time the address changes.
  var lastPath = location.pathname + location.search;
  function pageChanged() {
    var path = location.pathname + location.search;
    if (path === lastPath) return;
    lastPath = path;
    if (window.fbq) window.fbq('track', 'PageView');
  }
  ['pushState', 'replaceState'].forEach(function (method) {
    var original = history[method];
    history[method] = function () {
      var result = original.apply(this, arguments);
      pageChanged();
      return result;
    };
  });
  window.addEventListener('popstate', pageChanged);
})();
