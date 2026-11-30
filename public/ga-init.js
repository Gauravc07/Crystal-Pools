// Google Analytics start-up. A file rather than inline code because the site's security policy blocks inline scripts.
(function () {
  var id = document.currentScript && document.currentScript.getAttribute('data-id');
  if (!id) return;
  // Only the live website is measured: not 127.0.0.1, previews or other hosts.
  if (location.hostname !== 'www.crystalpools.in') return;
  window.dataLayer = window.dataLayer || [];
  window.gtag = function () { window.dataLayer.push(arguments); };
  window.gtag('js', new Date());
  window.gtag('config', id);
  // Google's script loads about 1 s after the page is ready, or sooner on the first interaction,
  // so visitors who leave quickly are still counted. Everything above is queued until it arrives.
  var loaded = false;
  function loadGtag() {
    if (loaded) return;
    loaded = true;
    var s = document.createElement('script');
    s.async = true;
    s.src = 'https://www.googletagmanager.com/gtag/js?id=' + encodeURIComponent(id);
    document.head.appendChild(s);
  }
  function later() { setTimeout(loadGtag, 1000); }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', later);
  else later();
  ['pointerdown', 'keydown', 'scroll', 'touchstart'].forEach(function (ev) {
    window.addEventListener(ev, loadGtag, { once: true, passive: true });
  });
  // Count call and WhatsApp clicks as leads
  document.addEventListener('click', function (e) {
    var a = e.target && e.target.closest && e.target.closest('a[href]');
    if (!a) return;
    var href = a.getAttribute('href') || '';
    if (href.indexOf('tel:') === 0) window.gtag('event', 'phone_click', { page_path: location.pathname });
    else if (href.indexOf('wa.me') !== -1) window.gtag('event', 'whatsapp_click', { page_path: location.pathname });
  }, true);
})();
