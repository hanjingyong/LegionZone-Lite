/* Legion Zone 精简版界面补丁 */
(function () {
  'use strict';

  // 显示页要隐藏的条目（保留：显卡模式 / 自动切换刷新率 / 一键防烧屏）
  var HIDE_DISPLAY_TITLES = ['显示模式', 'OverDrive', '色域转换'];

  // 仪表盘自适应放大：不超过 1.5 倍，且完整放进首页可视区域
  // （画布 810x448，底部 安静/均衡/野兽/超能 模式行在画布内，必须保证不被裁切）
  function fitDash() {
    var sec = document.querySelector('.home-monitor-section');
    var scroll = document.querySelector('.home-scroll');
    if (!sec || !scroll) return;
    var main = scroll.querySelector('main') || scroll;
    var cs = getComputedStyle(main);
    var w = main.clientWidth - parseFloat(cs.paddingLeft || 0) - parseFloat(cs.paddingRight || 0);
    var h = main.clientHeight - parseFloat(cs.paddingTop || 0) - parseFloat(cs.paddingBottom || 0);
    if (w < 200 || h < 200) return;
    var s = Math.min(1.5, (w - 4) / 810, (h - 4) / 448);
    if (s < 0.4) s = 0.4;
    var v = s.toFixed(4);
    if (sec.style.getPropertyValue('--dash-scale') !== v ||
        sec.style.getPropertyPriority('--dash-scale') !== 'important') {
      sec.style.setProperty('--dash-scale', v, 'important');
    }
  }

  function hide(el) {
    if (el && el.style) el.style.display = 'none';
  }

  // 按可见文本隐藏顶栏入口（AI游戏伙伴 / 对话）
  function hideByText(texts) {
    document.querySelectorAll('button, [role="button"], a, span, div, p').forEach(function (el) {
      if (el.childElementCount !== 0) return;
      var t = (el.textContent || '').trim();
      if (texts.indexOf(t) < 0) return;
      hide(el.closest('button') || el.closest('[role="button"]') || el.parentElement || el);
    });
    texts.forEach(function (t) {
      document.querySelectorAll('[aria-label="' + t + '"]').forEach(hide);
    });
  }

  function apply() {
    // 顶栏游戏搜索框（游戏中心残留，文本精确匹配整盒隐藏）
    document.querySelectorAll('div, span, a, button, p').forEach(function (el) {
      if ((el.textContent || '').trim() === '最近新上线的游戏') {
        var r = el.getBoundingClientRect();
        if (r.height > 0 && r.height < 90) hide(el);
      }
    });
    // 顶栏登录 / 账号
    document.querySelectorAll('[aria-label="登录"], .login, .user').forEach(hide);
    // 顶栏任务管理 / 实用工具（用户确认没用，删除）
    document.querySelectorAll('[aria-label^="任务管理"], [aria-label="实用工具"], .DownloadMenu, .utilities').forEach(hide);
    // 顶栏 AI 入口
    hideByText(['AI游戏伙伴', '对话', '最近新上线的游戏']);

    // 侧边栏：游戏中心 / 我的游戏 / 运营位（按 aria 兜底）
    ['游戏中心', '我的游戏', 'PC玩手游'].forEach(function (label) {
      document.querySelectorAll('[aria-label="' + label + '"]').forEach(function (e) {
        hide(e.closest('.lz-nav-item') || e.closest('.lite-nav-item') || e);
      });
    });

    // 我的设备：隐藏 外设 / 更多 标签
    document.querySelectorAll('.MyDevice header ul li > a').forEach(function (a) {
      if (a.classList.contains('Peripheral') || a.classList.contains('more')) {
        hide(a.closest('li') || a);
      }
    });

    // 显示页：按标题隐藏 li
    document.querySelectorAll('.Display main ul > li, .MyDevice .Display li').forEach(function (li) {
      var h = li.querySelector('h1');
      if (h && HIDE_DISPLAY_TITLES.indexOf(h.textContent.trim()) > -1) hide(li);
    });

    // 更多页：全部隐藏
    document.querySelectorAll('.More main ul > li, .MyDevice .More li').forEach(hide);

    // 自定义模式页：删除“热门自定义模式”“我的分享”两个标签（保留我的自定义模式），
    // 以及点进热门标签触发的引导气泡
    document.querySelectorAll('.Customsettings nav[role="tablist"] a, .Customsettings nav[role="tablist"] [role="tab"]').forEach(function (el) {
      var t = (el.textContent || '').trim();
      if (t === '热门自定义模式' || t === '我的分享') hide(el);
    });
    document.querySelectorAll('.HotCustomModeGuide').forEach(hide);

    fitDash();
  }

  // 生产包不暴露 __vue__：用 webpack jsonp 入口提取 require，再拿 module 3 的 store
  function grabStore() {
    if (window.__lzStore) return window.__lzStore;
    var jp = window.webpackJsonp;
    if (!jp) { for (var k in window) { if (/^webpackChunk/i.test(k)) { jp = window[k]; break; } } }
    if (jp && jp.push && !window.__lzReq) {
      try { jp.push([[9e9], { lzgrab: function (m, e, i) { window.__lzReq = i; } }, [['lzgrab']]]); } catch (e) {}
    }
    if (window.__lzReq) {
      try {
        var mod = window.__lzReq(3);
        if (mod && mod.a && mod.a.commit && mod.a.dispatch) window.__lzStore = mod.a;
      } catch (e) {}
    }
    return window.__lzStore;
  }

  // 能力标志修复：本机硬件真实支持（四性能模式 / OLED 防烧屏），
  // 但部分能力查询链路不回值导致入口不渲染。先走原生 dispatch，
  // 仍无值则按真实硬件在 store 层恢复标志。
  var triedThermal = false;
  var triedFeatures = false;
  function ensureFeatures() {
    var st = grabStore();
    if (!st || !st.state.nbPwmiCommon || !st.state.myDevice) return;
    var md = st.state.myDevice;

    var stm = st.state.nbPwmiCommon.supportThermalMode;
    if (stm && !stm.quiet && !triedThermal) {
      triedThermal = true;
      try { st.dispatch('nbPwmiCommon/setSupportThermalMode', (window.LZ_STATIC_DEV_INFO || {}).LZVersion); } catch (e) {}
      setTimeout(function () {
        var s2 = window.__lzStore && window.__lzStore.state.nbPwmiCommon.supportThermalMode;
        if (s2 && !s2.quiet) {
          window.__lzStore.commit('nbPwmiCommon/setSupportThermalMode', { quiet: true, balance: true, performance: true, extreme: true, custom: true });
        }
      }, 2500);
    }

    if (!triedFeatures) {
      triedFeatures = true;
      ['myDevice/setX100SupportSESDK', 'myDevice/setSupportOLED', 'myDevice/setZone4Support'].forEach(function (act) {
        try { st.dispatch(act); } catch (e) {}
      });
    }
    // 看门狗：页面重查会把标志写回 false，按真实硬件持续锁回
    if (!md.X100SupportSESDK) st.commit('myDevice/setX100SupportSESDK', true);
    if (!md.supportOLED) st.commit('myDevice/setSupportOLED', true);
  }
  var scheduled = false;
  function schedule() {
    if (scheduled) return;
    scheduled = true;
    requestAnimationFrame(function () {
      scheduled = false;
      apply();
    });
  }

  if (document.body) { apply(); } else { document.addEventListener('DOMContentLoaded', apply); }

  var mo = new MutationObserver(schedule);
  function start() {
    if (!document.body) { setTimeout(start, 200); return; }
    mo.observe(document.body, { childList: true, subtree: true });
  }
  start();

  window.addEventListener('hashchange', function () { setTimeout(apply, 120); });
  window.addEventListener('resize', function () { fitDash(); });
  // 软件自身会在 resize/切页时重写 --dash-scale，定时校回
  setInterval(fitDash, 600);
  setInterval(ensureFeatures, 1000);
})();
