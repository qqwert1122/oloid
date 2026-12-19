/* Oloid — 일반 웹용 동작 도우미. 의존성 없음.
 *
 * 마크업에 data 속성만 붙이면 동작한다.
 *   <button data-oloid-open="sheet-id">      → <dialog id="sheet-id">를 연다
 *   <button data-oloid-close="값">            → 감싼 dialog를 닫는다(returnValue=값)
 *   <div class="oloid-dropdown">...</div>     → 트리거·메뉴·키보드 동작
 *   Oloid.toast('저장했어요', { tone: 'success' })
 *
 * 시트(dialog)는 바깥(배경)을 누르면 닫힌다. 닫히지 않게 하려면
 * dialog에 data-oloid-persistent를 붙인다.
 */
(() => {
  const icons = { info: 'info', success: 'check', error: 'close', warning: 'schedule' };
  let toastEl = null;
  let toastTimer = 0;

  /** 위쪽에 잠깐 떠 있는 토스트. tone: info | success | error | warning */
  function toast(message, { tone = 'info', duration = 2000 } = {}) {
    dismissToast();
    const el = document.createElement('div');
    el.className = `oloid-toast oloid-toast--${tone}`;
    el.setAttribute('role', 'status');
    el.setAttribute('aria-live', 'polite');
    const icon = document.createElement('span');
    icon.className = `oloid-icon oloid-icon--${icons[tone] ?? 'info'}`;
    const text = document.createElement('span');
    text.textContent = message;
    el.append(icon, text);
    // 테마가 걸린 가장 가까운 컨테이너(없으면 body)에 붙여 색을 맞춘다.
    const host = document.activeElement?.closest?.('[data-oloid-theme]') ?? document.body;
    host.append(el);
    toastEl = el;
    toastTimer = setTimeout(dismissToast, duration);
  }

  function dismissToast() {
    clearTimeout(toastTimer);
    toastEl?.remove();
    toastEl = null;
  }

  /** dialog를 모달로 연다. 닫힐 때 returnValue로 결과를 돌려준다. */
  function openSheet(target) {
    const dialog = typeof target === 'string' ? document.getElementById(target) : target;
    if (!dialog || dialog.open) return Promise.resolve(null);
    dialog.returnValue = '';
    dialog.showModal();
    return new Promise((resolve) => {
      dialog.addEventListener('close', () => resolve(dialog.returnValue || null), { once: true });
    });
  }

  function closeSheet(target, value = '') {
    const dialog = typeof target === 'string' ? document.getElementById(target) : target;
    dialog?.close(value);
  }

  function setupDropdown(root) {
    const trigger = root.querySelector('.oloid-dropdown-trigger');
    const menu = root.querySelector('.oloid-dropdown-menu');
    if (!trigger || !menu || root.dataset.oloidReady) return;
    root.dataset.oloidReady = '1';
    const items = () => [...menu.querySelectorAll('.oloid-dropdown-item:not([aria-disabled="true"])')];
    trigger.setAttribute('aria-haspopup', 'listbox');
    trigger.setAttribute('aria-expanded', 'false');
    menu.setAttribute('role', 'listbox');
    menu.hidden = true;
    for (const item of menu.querySelectorAll('.oloid-dropdown-item')) {
      item.setAttribute('role', 'option');
      item.tabIndex = -1;
    }

    const open = () => {
      menu.hidden = false;
      trigger.setAttribute('aria-expanded', 'true');
      (menu.querySelector('[aria-selected="true"]') ?? items()[0])?.focus();
    };
    const close = (focusTrigger) => {
      menu.hidden = true;
      trigger.setAttribute('aria-expanded', 'false');
      if (focusTrigger) trigger.focus();
    };
    const choose = (item) => {
      if (item.getAttribute('aria-disabled') === 'true') return;
      for (const other of menu.querySelectorAll('.oloid-dropdown-item')) {
        other.setAttribute('aria-selected', String(other === item));
      }
      const label = trigger.querySelector('[data-oloid-label]');
      if (label) label.textContent = item.textContent.trim();
      close(true);
      root.dispatchEvent(new CustomEvent('oloid-change', {
        bubbles: true,
        detail: { value: item.dataset.value ?? item.textContent.trim() },
      }));
    };

    trigger.addEventListener('click', () => (menu.hidden ? open() : close(false)));
    menu.addEventListener('click', (e) => {
      const item = e.target.closest('.oloid-dropdown-item');
      if (item) choose(item);
    });
    menu.addEventListener('keydown', (e) => {
      const list = items();
      const i = list.indexOf(document.activeElement);
      if (e.key === 'ArrowDown') { e.preventDefault(); list[(i + 1) % list.length]?.focus(); }
      if (e.key === 'ArrowUp') { e.preventDefault(); list[(i - 1 + list.length) % list.length]?.focus(); }
      if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); if (list[i]) choose(list[i]); }
      if (e.key === 'Escape') { e.preventDefault(); close(true); }
      if (e.key === 'Tab') close(false);
    });
    document.addEventListener('click', (e) => { if (!root.contains(e.target)) close(false); });
  }

  document.addEventListener('click', (e) => {
    const opener = e.target.closest('[data-oloid-open]');
    if (opener) { openSheet(opener.dataset.oloidOpen); return; }
    const closer = e.target.closest('[data-oloid-close]');
    if (closer) { closeSheet(closer.closest('dialog'), closer.dataset.oloidClose); return; }
    // 배경(::backdrop)을 누르면 이벤트 대상이 dialog 자신이다.
    if (e.target instanceof HTMLDialogElement && e.target.matches('.oloid-sheet')
        && !e.target.hasAttribute('data-oloid-persistent')) {
      const r = e.target.getBoundingClientRect();
      const inside = e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom;
      if (!inside) e.target.close('');
    }
  });

  const init = (root = document) => root.querySelectorAll('.oloid-dropdown').forEach(setupDropdown);
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => init());
  else init();

  window.Oloid = { toast, dismissToast, openSheet, closeSheet, init };
})();
