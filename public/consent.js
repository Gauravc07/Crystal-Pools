// Cookie consent for the live website. Nothing that tracks visitors (the Meta Pixel) loads until the
// visitor accepts. The choice is remembered in the browser. A file rather than inline code because the
// site's security policy blocks inline scripts.
(function () {
  var KEY = 'cp_cookie_consent';
  var HOST = 'www.crystalpools.in';
  if (location.hostname !== HOST) return;

  function read() { try { return localStorage.getItem(KEY); } catch (e) { return null; } }
  function save(value) { try { localStorage.setItem(KEY, value); } catch (e) { /* storage blocked: the banner shows again next time */ } }

  function loadPixel() {
    if (window.__cpPixelRequested) return;
    window.__cpPixelRequested = true;
    var s = document.createElement('script');
    s.src = '/meta-pixel.js';
    s.async = true;
    document.head.appendChild(s);
  }

  // Visitors who accepted earlier get the pixel straight away.
  if (read() === 'accepted') loadPixel();
  if (read()) return;

  function banner() {
    var box = document.createElement('div');
    box.setAttribute('role', 'dialog');
    box.setAttribute('aria-label', 'Cookie consent');
    box.style.cssText = 'position:fixed;left:0;right:0;bottom:0;z-index:9999;background:#0b2a5b;color:#fff;padding:14px 18px;display:flex;flex-wrap:wrap;gap:12px;align-items:center;justify-content:space-between;font:14px/1.5 system-ui,Arial,sans-serif;box-shadow:0 -4px 18px rgba(0,0,0,.2)';

    var text = document.createElement('p');
    text.style.cssText = 'margin:0;flex:1 1 360px';
    text.textContent = 'We use cookies to measure our website and to show you relevant advertising (Meta Pixel). Accept to allow them, or reject to continue without them.';

    var actions = document.createElement('div');
    actions.style.cssText = 'display:flex;gap:10px';

    var reject = document.createElement('button');
    reject.type = 'button';
    reject.textContent = 'Reject';
    reject.style.cssText = 'background:transparent;color:#fff;border:1px solid #fff;border-radius:6px;padding:8px 16px;cursor:pointer;font:inherit';

    var accept = document.createElement('button');
    accept.type = 'button';
    accept.textContent = 'Accept';
    accept.style.cssText = 'background:#f9c80e;color:#0b2a5b;border:0;border-radius:6px;padding:8px 16px;cursor:pointer;font:inherit;font-weight:600';

    function close(value) {
      save(value);
      if (box.parentNode) box.parentNode.removeChild(box);
    }
    accept.addEventListener('click', function () { close('accepted'); loadPixel(); });
    reject.addEventListener('click', function () { close('rejected'); });

    actions.appendChild(reject);
    actions.appendChild(accept);
    box.appendChild(text);
    box.appendChild(actions);
    document.body.appendChild(box);
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', banner);
  else banner();
})();
