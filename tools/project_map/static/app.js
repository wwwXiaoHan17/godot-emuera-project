/* project_map 前端：数据来自 window.__MAP__（服务端扫描），只读渲染。
   注意：字符串拼接风格，避免模板字符串（本项目生成时用）——改代码直接改这里即可。 */
(() => {
  "use strict";

  const DATA = window.__MAP__;
  const $ = (sel, root) => (root || document).querySelector(sel);
  const $$ = (sel, root) => Array.prototype.slice.call((root || document).querySelectorAll(sel));
  const esc = (s) => String(s == null ? "" : s).replace(/[&<>"']/g, (c) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"
  }[c]));
  const num = (n) => Number(n || 0).toLocaleString("en-US");
  const cssEsc = (v) => String(v).replace(/["\\]/g, "\\$&");

  const classByName = DATA.classes;
  const fileByPath = new Map(DATA.files.map((f) => [f.path, f]));
  const classOfFile = new Map();
  Object.keys(classByName).forEach((name) => classOfFile.set(classByName[name].path, name));

  const usesByFile = new Map();
  Object.keys(DATA.refs).forEach((cls) => {
    DATA.refs[cls].forEach((f) => {
      if (!usesByFile.has(f)) usesByFile.set(f, []);
      usesByFile.get(f).push(cls);
    });
  });

  const state = { tab: "layers", selectedClass: null, theme: localStorage.getItem("pm-theme") || "dark", searchCursor: -1 };

  // ---------- 错误可见化（本地工具：出错直接贴在页面上） ----------
  function showFatal(message) {
    const box = document.createElement("div");
    box.style.cssText = "position:fixed;left:16px;bottom:16px;z-index:999;max-width:70vw;padding:12px 16px;" +
      "background:#2a0e0e;color:#ffb4b4;border:1px solid #f25959;border-radius:4px;font:12px/1.6 monospace;white-space:pre-wrap";
    box.textContent = "页面脚本错误：\n" + message;
    document.body.appendChild(box);
  }
  window.addEventListener("error", (e) => showFatal(e.message + " @ " + (e.filename || "") + ":" + (e.lineno || "")));

  // ---------- 主题 ----------
  function applyTheme() { document.documentElement.setAttribute("data-theme", state.theme); }
  function toggleTheme() {
    state.theme = state.theme === "dark" ? "light" : "dark";
    localStorage.setItem("pm-theme", state.theme);
    applyTheme();
  }

  // ---------- 统计 / 现状 ----------
  function renderStats() {
    const s = DATA.stats;
    const passing = s.checks - s.checks_failing;
    const cells = [
      { label: "文件总数", value: num(s.files), cls: "" },
      { label: "GDScript", value: num(s.gd_files), cls: "accent" },
      { label: "代码行", value: num(s.gd_loc), cls: "" },
      { label: "类", value: num(s.classes), cls: "" },
      { label: "check 通过", value: String(passing), unit: "/ " + s.checks, cls: passing === s.checks ? "accent" : "amber" },
      { label: "已知问题", value: String(s.issues_red), unit: " 红 · " + s.issues_amber + " 黄", cls: "red" }
    ];
    const out = [];
    cells.forEach((c) => {
      out.push('<div class="stat ' + c.cls + '">');
      out.push('<div class="stat-label">' + esc(c.label) + "</div>");
      out.push('<div class="stat-value">' + esc(c.value) + (c.unit ? "<small>" + esc(c.unit) + "</small>" : "") + "</div>");
      out.push("</div>");
    });
    $("#stats").innerHTML = out.join("");
  }

  function renderIssues() {
    const out = [];
    DATA.issues.forEach((issue, i) => {
      out.push('<article class="issue tone-' + esc(issue.tone) + '">');
      out.push('<div class="issue-head">');
      out.push('<span class="issue-idx">' + String(i + 1).padStart(2, "0") + "</span>");
      out.push('<span class="issue-title">' + esc(issue.title) + "</span>");
      out.push("</div>");
      out.push('<p class="issue-detail">' + esc(issue.detail) + "</p>");
      if (issue.refs.length) {
        out.push('<div class="issue-refs">');
        issue.refs.forEach((r) => {
          out.push('<button class="ref-chip" data-open-path="' + esc(r.path) + '">' + esc(r.path) + "</button>");
        });
        out.push("</div>");
      }
      out.push("</article>");
    });
    $("#issueStrip").innerHTML = out.join("");
  }

  // ---------- 分层 ----------
  function toneClass(tone) {
    return tone && tone !== "none" && tone !== "gray" ? " tone-" + tone : "";
  }
  function dotClass(tone) {
    if (tone === "amber") return "amber";
    if (tone === "red") return "red";
    if (tone === "accent") return "accent";
    return "gray";
  }

  function renderLayers() {
    const out = [];
    DATA.layers.forEach((layer, i) => {
      out.push('<section class="layer tone-' + esc(layer.tone) + '" data-layer="' + esc(layer.id) + '">');
      out.push('<div class="layer-rail"><span class="layer-idx">' + String(i + 1).padStart(2, "0") + "</span><span class=\"layer-vline\"></span></div>");
      out.push('<div class="layer-meta">');
      out.push('<div class="layer-name"><i class="dot ' + dotClass(layer.tone) + '"></i>' + esc(layer.name) + "</div>");
      out.push('<p class="layer-note">' + esc(layer.note) + "</p>");
      out.push('<div class="layer-counts"><b>' + num(layer.file_count) + "</b> 文件 · <b>" + num(layer.loc) + "</b> 行</div>");
      out.push("</div>");
      out.push('<div class="layer-body">');

      if (layer.key_classes.length) {
        out.push('<div class="node-row">');
        layer.key_classes.forEach((c) => {
          out.push('<button class="node' + toneClass(c.tone) + '" data-class="' + esc(c.name) + '" title="' + esc(c.path) + '">');
          out.push(esc(c.name) + '<span class="node-ext">' + esc(c.extends || "RefCounted") + "</span>");
          out.push("</button>");
        });
        out.push("</div>");
      }

      const modules = layer.modules || [];
      const shown = modules.slice(0, 8);
      const rest = modules.slice(8);
      out.push('<div class="module-row">');
      shown.forEach((m) => {
        out.push('<button class="module" data-dir="' + esc(m.dir) + '"><b>' + esc(m.dir) + "</b><span>" + m.files + " 文件 · " + num(m.loc) + "</span></button>");
      });
      out.push("</div>");
      if (rest.length) {
        out.push('<details class="cmd-details"><summary>其余 ' + rest.length + ' 个目录</summary><div class="cmd-list">');
        rest.forEach((m) => {
          out.push('<button class="module" data-dir="' + esc(m.dir) + '"><b>' + esc(m.dir) + "</b><span>" + m.files + "</span></button>");
        });
        out.push("</div></details>");
      }
      if (layer.commands && layer.commands.length) {
        out.push('<details class="cmd-details"><summary>Command 明细（' + layer.commands.length + '）</summary><div class="cmd-list">');
        layer.commands.forEach((c) => out.push('<button class="cmd" data-class="' + esc(c.name) + '">' + esc(c.name) + "</button>"));
        out.push("</div></details>");
      }
      out.push("</div></section>");
    });
    // svg 必须和层内容一起重建（innerHTML 会把它一起冲掉）
    $("#layerStack").innerHTML = '<svg class="edge-layer" id="edgeLayer" aria-hidden="true"></svg>' + out.join("");
  }

  function selectClass(name) {
    if (state.selectedClass === name) { clearSelection(); return; }
    const cls = classByName[name];
    if (!cls) return;
    state.selectedClass = name;
    const stack = $("#layerStack");
    const outClasses = new Set((usesByFile.get(cls.path) || []).filter((c) => c !== name));
    const inClasses = new Set();
    (DATA.refs[name] || []).forEach((f) => { const other = classOfFile.get(f); if (other) inClasses.add(other); });
    inClasses.delete(name);

    $$(".node", stack).forEach((el) => {
      el.classList.remove("is-selected", "is-related", "is-dim");
      const target = el.dataset.class;
      if (target === name) el.classList.add("is-selected");
      else if (outClasses.has(target) || inClasses.has(target)) el.classList.add("is-related");
      else el.classList.add("is-dim");
    });
    drawEdges(name, outClasses, inClasses);
    openClass(name, "drawer");
  }

  function clearSelection() {
    state.selectedClass = null;
    $$(".node").forEach((el) => el.classList.remove("is-selected", "is-related", "is-dim"));
    $("#edgeLayer").innerHTML = "";
    closeDrawer();
  }

  function centerOf(el, base) {
    const rect = el.getBoundingClientRect();
    return { x: rect.left - base.left + rect.width / 2, y: rect.top - base.top + rect.height / 2 };
  }

  function drawEdges(name, outClasses, inClasses) {
    const svg = $("#edgeLayer");
    const stack = $("#layerStack");
    svg.innerHTML = "";
    const base = stack.getBoundingClientRect();
    svg.setAttribute("viewBox", "0 0 " + base.width + " " + base.height);
    const selectedEl = $('.node[data-class="' + cssEsc(name) + '"]', stack);
    if (!selectedEl) return;
    const from = centerOf(selectedEl, base);
    const paths = [];
    outClasses.forEach((target) => {
      const el = $('.node[data-class="' + cssEsc(target) + '"]', stack);
      if (el) paths.push({ to: centerOf(el, base), kind: "out" });
    });
    inClasses.forEach((target) => {
      const el = $('.node[data-class="' + cssEsc(target) + '"]', stack);
      if (el) paths.push({ to: centerOf(el, base), kind: "in" });
    });
    // 只画离得最近的 14 条：全画会变成蜘蛛网。
    paths.sort((a, b) => Math.abs(a.to.y - from.y) - Math.abs(b.to.y - from.y));
    const shownPaths = paths.slice(0, 14);
    shownPaths.forEach((item) => {
      const to = item.to;
      const dx = Math.max(40, Math.abs(to.x - from.x) / 2);
      const d = "M" + from.x + "," + from.y + " C" + (from.x + dx) + "," + from.y + " " + (to.x - dx) + "," + to.y + " " + to.x + "," + to.y;
      const p = document.createElementNS("http://www.w3.org/2000/svg", "path");
      p.setAttribute("d", d);
      p.setAttribute("fill", "none");
      p.setAttribute("stroke", item.kind === "out" ? "var(--accent)" : "var(--dim)");
      p.setAttribute("stroke-width", "1.2");
      p.setAttribute("stroke-dasharray", item.kind === "out" ? "0" : "4 4");
      p.setAttribute("opacity", item.kind === "out" ? "0.9" : "0.65");
      svg.appendChild(p);
    });
  }

  // ---------- 抽屉 / 详情 ----------
  function openDrawer() { $("#drawer").classList.add("is-open"); $("#drawer").setAttribute("aria-hidden", "false"); }
  function closeDrawer() {
    $("#drawer").classList.remove("is-open");
    $("#drawer").setAttribute("aria-hidden", "true");
    $("#drawerBody").innerHTML = "";
  }

  function previewPath(p) { return "/raw/" + p.split("/").map(encodeURIComponent).join("/"); }

  function renderPreview(p, container) {
    const box = container.querySelector(".code-preview");
    if (!box) return;
    fetch(previewPath(p)).then((res) => {
      if (!res.ok) throw new Error("HTTP " + res.status);
      return res.json();
    }).then((data) => {
      const lines = data.lines.slice(0, 160).map((line, i) =>
        '<span class="ln">' + String(i + 1).padStart(3, " ") + "</span>" + esc(line));
      box.innerHTML = lines.join("\n") + (data.total > 160 ? "\n" + '<span class="ln">…</span> 共 ' + data.total + " 行" : "");
    }).catch((err) => { box.textContent = "（读不到源码：" + err.message + "）"; });
  }

  function refsHtml(cls) {
    const inFiles = DATA.refs[cls.name] || [];
    const outClasses = (usesByFile.get(cls.path) || []).filter((c) => c !== cls.name && classByName[c]);
    const blocks = [];
    blocks.push('<div class="subhead">被谁引用（' + inFiles.length + '）</div>');
    if (inFiles.length) {
      inFiles.slice(0, 40).forEach((f) => {
        blocks.push('<button class="link-row" data-open-path="' + esc(f) + '"><span class="lr-k">file</span>' + esc(f) + "</button>");
      });
    } else { blocks.push('<p class="empty-hint">无</p>'); }
    blocks.push('<div class="subhead">引用了谁（' + outClasses.length + '）</div>');
    if (outClasses.length) {
      outClasses.forEach((c) => {
        blocks.push('<button class="link-row" data-open-class="' + esc(c) + '"><span class="lr-k">class</span>' + esc(c) + "</button>");
      });
    } else { blocks.push('<p class="empty-hint">无</p>'); }
    return blocks.join("");
  }

  function bindDetail(container) {
    $$("[data-open-path]", container).forEach((btn) => {
      btn.addEventListener("click", (e) => {
        e.stopPropagation();
        openPath(btn.dataset.openPath, container.id === "treeDetail" ? "pane" : "drawer");
      });
    });
    $$("[data-open-class]", container).forEach((btn) => {
      btn.addEventListener("click", () => openClass(btn.dataset.openClass, container.id === "treeDetail" ? "pane" : "drawer"));
    });
    const copy = $("[data-copy]", container);
    if (copy) {
      copy.addEventListener("click", () => {
        const text = copy.dataset.copy;
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).then(() => {
            copy.textContent = "已复制";
            copy.classList.add("is-done");
            setTimeout(() => { copy.textContent = "复制路径"; copy.classList.remove("is-done"); }, 1200);
          }).catch(() => { copy.textContent = "复制失败"; });
        } else {
          window.prompt("复制路径：", text);
        }
      });
    }
    $$("[data-jump]", container).forEach((btn) => {
      btn.addEventListener("click", () => {
        switchTab("tree");
        expandToDir(btn.dataset.jump);
        selectTreePath(btn.dataset.jump);
      });
    });
  }

  function renderDetail(target, fill) {
    if (target === "pane") {
      switchTab("tree", { silent: true });
      fill($("#treeDetail"));
      bindDetail($("#treeDetail"));
    } else {
      openDrawer();
      fill($("#drawerBody"));
      bindDetail($("#drawerBody"));
    }
  }

  function openPath(p, target) {
    if (!p) return;
    if (p.charAt(p.length - 1) === "/") {
      const files = DATA.files.filter((f) => f.path.indexOf(p) === 0).slice(0, 60);
      renderDetail(target || "drawer", (container) => {
        const out = ['<p class="detail-path">' + esc(p) + '</p><div class="subhead">目录下的文件（前 60 个）</div>'];
        files.forEach((f) => out.push('<button class="link-row" data-open-path="' + esc(f.path) + '"><span class="lr-k">' + esc(f.ext) + "</span>" + esc(f.path) + "</button>"));
        container.innerHTML = out.join("");
      });
      return;
    }
    const cls = classOfFile.get(p);
    if (cls) openClass(cls, target);
    else openFile(p, target);
  }

  function openClass(name, target) {
    const cls = classByName[name];
    if (!cls) return;
    renderDetail(target || "drawer", (container) => {
      const out = [];
      out.push('<p class="drawer-kicker" style="margin:0 0 6px">' + esc(cls.layer) + "</p>");
      out.push('<h3 class="detail-title">' + esc(cls.name) + "</h3>");
      out.push('<p class="detail-path">' + esc(cls.path) + "</p>");
      out.push('<dl class="kv">');
      out.push("<dt>层</dt><dd>" + esc(cls.layer) + "</dd>");
      out.push("<dt>继承</dt><dd>" + esc(cls.extends || "—") + "</dd>");
      out.push("<dt>行数</dt><dd>" + num(cls.loc) + "</dd>");
      out.push("<dt>修改</dt><dd>" + esc(cls.mtime) + "</dd>");
      out.push("</dl>");
      out.push('<div class="chip-row">');
      out.push('<button class="copy-btn" data-copy="res://' + esc(cls.path) + '">复制路径</button>');
      out.push('<button class="copy-btn" data-jump="' + esc(cls.path) + '">在目录树中定位</button>');
      out.push("</div>");
      out.push(refsHtml(cls));
      out.push('<div class="subhead">源码预览</div>');
      out.push('<pre class="code-preview">加载中…</pre>');
      container.innerHTML = out.join("");
      renderPreview(cls.path, container);
    });
  }

  function openFile(p, target) {
    const file = fileByPath.get(p);
    const cls = classOfFile.get(p);
    renderDetail(target || "drawer", (container) => {
      const out = [];
      out.push('<p class="drawer-kicker" style="margin:0 0 6px">文件</p>');
      out.push('<h3 class="detail-title">' + esc(p.split("/").pop()) + "</h3>");
      out.push('<p class="detail-path">' + esc(p) + "</p>");
      out.push('<dl class="kv">');
      out.push("<dt>层</dt><dd>" + esc(file ? file.layer : "—") + "</dd>");
      out.push("<dt>类型</dt><dd>." + esc(file ? file.ext : "") + "</dd>");
      out.push("<dt>行数</dt><dd>" + num(file ? file.loc : 0) + "</dd>");
      out.push("<dt>修改</dt><dd>" + esc(file ? file.mtime : "—") + "</dd>");
      if (cls) out.push("<dt>类</dt><dd>" + esc(cls) + "</dd>");
      out.push("</dl>");
      out.push('<div class="chip-row">');
      out.push('<button class="copy-btn" data-copy="res://' + esc(p) + '">复制路径</button>');
      out.push('<button class="copy-btn" data-jump="' + esc(p) + '">在目录树中定位</button>');
      out.push("</div>");
      if (cls) out.push(refsHtml(classByName[cls]));
      out.push('<div class="subhead">源码预览</div><pre class="code-preview">加载中…</pre>');
      container.innerHTML = out.join("");
      renderPreview(p, container);
    });
  }

  // ---------- 目录树 ----------
  const expanded = new Set(["", "scripts", "game"]);
  let treeSelected = null;

  function treeNodeHtml(node, depth) {
    if (node.type === "file") {
      const out = [];
      out.push('<button class="tree-row' + (node.tone && node.tone !== "none" ? " tone-" + node.tone : "") + '" data-path="' + esc(node.path) + '">');
      out.push('<span class="tree-chev"></span>');
      if (node.tone && node.tone !== "none") out.push('<i class="tone-dot tone-' + node.tone + '"></i>');
      out.push('<span class="tree-name">' + esc(node.name) + "</span>");
      out.push('<span class="tree-ext">' + esc(node.ext) + "</span>");
      out.push('<span class="tree-meta"><span>' + (node.loc ? num(node.loc) + " 行" : "") + "</span></span>");
      out.push("</button>");
      return out.join("");
    }
    const isOpen = expanded.has(node.path);
    const out = [];
    out.push('<div class="tree-dir" data-dir-path="' + esc(node.path) + '">');
    out.push('<button class="tree-row is-dir" data-path="' + esc(node.path) + '">');
    out.push('<span class="tree-chev">' + (isOpen ? "▾" : "▸") + "</span>");
    out.push('<span class="tree-name">' + esc(node.name) + "/</span>");
    out.push('<span class="tree-meta"><span>' + num(node.count) + " 文件</span><span>" + num(node.loc) + " 行</span></span>");
    out.push("</button>");
    out.push('<div class="tree-children' + (isOpen ? "" : " is-hidden") + '">');
    node.children.forEach((child) => out.push(treeNodeHtml(child, depth + 1)));
    out.push("</div></div>");
    return out.join("");
  }

  function renderTree() {
    $("#tree").innerHTML = DATA.tree.children.map((child) => treeNodeHtml(child, 1)).join("");
    $$("#tree .tree-row").forEach((row) => {
      row.addEventListener("click", () => {
        if (row.classList.contains("is-dir")) toggleDir(row.dataset.path);
        else selectTreePath(row.dataset.path);
      });
    });
  }

  function toggleDir(path) {
    if (expanded.has(path)) expanded.delete(path); else expanded.add(path);
    const wrapper = $('[data-dir-path="' + cssEsc(path) + '"]');
    if (!wrapper) return;
    const children = wrapper.querySelector(":scope > .tree-children");
    const chev = wrapper.querySelector(":scope > .tree-row .tree-chev");
    if (expanded.has(path)) { children.classList.remove("is-hidden"); chev.textContent = "▾"; }
    else { children.classList.add("is-hidden"); chev.textContent = "▸"; }
  }

  function expandToDir(p) {
    const parts = p.split("/").filter(Boolean);
    let acc = "";
    expanded.add("");
    parts.forEach((part) => { acc = acc ? acc + "/" + part : part; expanded.add(acc); });
    renderTree();
    if (treeSelected) {
      $$("#tree .tree-row").forEach((row) => row.classList.toggle("is-selected", row.dataset.path === treeSelected));
    }
  }

  function selectTreePath(p) {
    treeSelected = p;
    $$("#tree .tree-row").forEach((row) => row.classList.toggle("is-selected", row.dataset.path === p));
    const row = $('[data-path="' + cssEsc(p) + '"]', $("#tree"));
    if (row) $("#tree").scrollTop = Math.max(0, row.offsetTop - 120);
    renderDetail("pane", (container) => { container.innerHTML = ""; });
    openPath(p, "pane");
  }

  // ---------- 链路 ----------
  function renderChains() {
    const out = [];
    DATA.chains.forEach((chain, i) => {
      out.push('<article class="chain">');
      out.push('<div class="chain-head"><span class="chain-no">' + String(i + 1).padStart(2, "0") + "</span>");
      out.push('<span class="chain-name">' + esc(chain.name) + "</span></div>");
      out.push('<p class="chain-note">' + esc(chain.note) + "</p>");
      out.push('<div class="step-list">');
      chain.steps.forEach((step, j) => {
        out.push('<button class="step" data-open-path="' + esc(step.path) + '">');
        out.push('<span class="step-idx">' + String(j + 1).padStart(2, "0") + "</span>");
        out.push("<span>");
        out.push('<span class="step-label">' + esc(step.label) + "</span>");
        out.push('<div class="step-path">' + esc(step.path) + "</div>");
        out.push('<p class="step-note">' + esc(step.note) + "</p>");
        out.push("</span></button>");
      });
      out.push("</div></article>");
    });
    $("#chainGrid").innerHTML = out.join("");
  }

  // ---------- 内容清单 ----------
  function consumerKind(p) {
    if (p.indexOf("scripts/systems/") === 0) return "System";
    if (p.indexOf("scripts/commands/") === 0) return "Command";
    if (p.indexOf("scripts/utilities/") === 0) return "Utility";
    if (p.indexOf("scripts/engine/") === 0) return "Engine";
    if (p.indexOf("game/") === 0) return "Content";
    if (p.indexOf("tests/") === 0) return "Test";
    return "File";
  }

  function renderManifests() {
    const out = [];
    DATA.manifests.forEach((m) => {
      out.push('<article class="manifest tone-' + esc(m.tone) + '">');
      out.push('<div class="manifest-head"><i class="dot ' + dotClass(m.tone) + '"></i><div>');
      out.push('<div class="manifest-kind">KIND · ' + esc(m.kind_value) + "</div>");
      out.push('<div class="manifest-title">' + esc(m.kind) + " 清单</div></div></div>");
      out.push('<button class="link-row" data-open-path="' + esc(m.file) + '" style="padding:0;color:var(--dim-2);font-size:10.5px">' + esc(m.file) + "</button>");
      out.push('<p class="manifest-note">' + esc(m.note) + "</p>");
      out.push('<div class="entry-table">');
      if (m.entries.length) {
        m.entries.forEach((entry) => {
          out.push('<div class="entry">');
          out.push('<span class="entry-id">&amp;&quot;' + esc(entry.id) + '&quot;</span><span class="entry-arrow">→</span>');
          out.push('<button class="link-row" data-open-path="' + esc(entry.path) + '" style="padding:0"><span class="lr-k"></span>' + esc(entry.path) + "</button>");
          out.push('<span class="entry-status">' + (entry.exists ? "已登记" : "文件缺失") + "</span>");
          out.push("</div>");
        });
      } else {
        out.push('<p class="empty-hint">（空清单）</p>');
      }
      out.push("</div>");
      out.push('<div class="subhead">消费方（自动扫描类名引用）</div>');
      out.push('<div class="consumer-list">');
      if (m.consumers.length) {
        m.consumers.forEach((c) => out.push('<button class="consumer" data-open-path="' + esc(c) + '"><span class="c-kind">' + esc(consumerKind(c)) + "</span>" + esc(c) + "</button>"));
      } else {
        out.push('<p class="empty-hint">无</p>');
      }
      out.push("</div></article>");
    });
    $("#manifestGrid").innerHTML = out.join("");

    const reader = DATA.reader;
    let readerHtml = ['<div class="flow-title"><i class="dot accent"></i>' + esc(reader.class) + "</div>"];
    readerHtml.push('<p class="flow-sub">唯一读取入口：建表 / 查询 / 扫目录 / 漏登记都走这里。<br>' + esc(reader.path) + "</p>");
    readerHtml.push('<div class="api-list">');
    reader.api.forEach((a) => readerHtml.push('<span class="api">' + esc(a) + "</span>"));
    readerHtml.push("</div>");
    if (reader.files.length) {
      readerHtml.push('<div class="subhead">被谁使用</div><div class="consumer-list">');
      reader.files.forEach((f) => readerHtml.push('<button class="consumer" data-open-path="' + esc(f) + '"><span class="c-kind">' + esc(consumerKind(f)) + "</span>" + esc(f) + "</button>"));
      readerHtml.push("</div>");
    }
    $("#flowReader").innerHTML = readerHtml.join("");

    const checkHtml = [];
    checkHtml.push('<div class="flow-title"><i class="dot accent"></i>校验与加内容约定</div>');
    checkHtml.push('<p class="flow-sub">DebugSystem.init() 启动时统一扫三份清单：有文件没登记就警告；角色清单额外核对「键 vs 原型 id」。</p>');
    checkHtml.push('<dl class="kv">');
    checkHtml.push("<dt>加一条内容</dt><dd>内容目录加文件 + 清单 ENTRIES 加一行</dd>");
    checkHtml.push("<dt>加一种种类</dt><dd>新建一份清单 + DebugSystem 的 MANIFEST_SPECS 加一行</dd>");
    checkHtml.push("<dt>编译期保障</dt><dd>清单用 preload：文件被删直接编译报错</dd>");
    checkHtml.push("</dl>");
    checkHtml.push('<div class="api-list">');
    checkHtml.push('<button class="api" data-open-path="scripts/systems/debug_system.gd" style="background:none;cursor:pointer">DebugSystem.init()</button>');
    checkHtml.push('<button class="api" data-open-path="tests/check_kojo_manifest.gd" style="background:none;cursor:pointer">check_kojo_manifest</button>');
    checkHtml.push('<button class="api" data-open-path="tests/check_event_manifest.gd" style="background:none;cursor:pointer">check_event_manifest</button>');
    checkHtml.push("</div>");
    $("#flowCheck").innerHTML = checkHtml.join("");
  }

  // ---------- Tab ----------
  function switchTab(tab, opts) {
    opts = opts || {};
    state.tab = tab;
    $$(".tab").forEach((btn) => {
      const active = btn.dataset.tab === tab;
      btn.classList.toggle("is-active", active);
      btn.setAttribute("aria-selected", String(active));
    });
    $$(".panel").forEach((panel) => panel.classList.toggle("is-active", panel.id === "panel-" + tab));
    try { history.replaceState(null, "", "#" + tab); } catch (err) { /* file:// 下忽略 */ }
    if (!opts.silent && tab !== "layers") {
      state.selectedClass = null;
      $("#edgeLayer").innerHTML = "";
      $$(".node").forEach((el) => el.classList.remove("is-selected", "is-related", "is-dim"));
    }
    if (!opts.silent && tab !== "tree") closeDrawer();
  }

  // ---------- 搜索 ----------
  function buildSearchIndex() {
    const items = [];
    Object.keys(classByName).forEach((name) => {
      const c = classByName[name];
      if (c.external) return;
      items.push({ kind: "class", label: c.name, path: c.path, text: (c.name + " " + c.path).toLowerCase() });
    });
    DATA.files.forEach((f) => items.push({ kind: "file", label: f.path.split("/").pop(), path: f.path, text: f.path.toLowerCase() }));
    DATA.manifests.forEach((m) => m.entries.forEach((entry) => {
      items.push({ kind: "manifest", label: m.kind + " · " + entry.id, path: entry.path, text: (m.kind + " " + entry.id + " " + entry.path).toLowerCase() });
    }));
    return items;
  }
  const searchIndex = buildSearchIndex();

  function runSearch(query) {
    const box = $("#searchResults");
    const q = query.trim().toLowerCase();
    if (!q) { box.hidden = true; box.innerHTML = ""; return; }
    const hits = searchIndex.filter((item) => item.text.indexOf(q) >= 0).slice(0, 24);
    if (!hits.length) { box.hidden = false; box.innerHTML = '<div class="sr-empty">没有匹配：' + esc(query) + "</div>"; return; }
    const groups = {};
    hits.forEach((h) => { if (!groups[h.kind]) groups[h.kind] = []; groups[h.kind].push(h); });
    const kindName = { class: "类", file: "文件", manifest: "清单" };
    const out = [];
    Object.keys(groups).forEach((kind) => {
      out.push('<div class="sr-group">' + kindName[kind] + "</div>");
      groups[kind].forEach((row) => {
        out.push('<button class="sr-row" data-sr-path="' + esc(row.path) + '">');
        out.push('<span class="sr-kind">' + esc(kindName[kind]) + "</span>" + esc(row.label));
        out.push('<span class="sr-path">' + esc(row.path) + "</span></button>");
      });
    });
    box.innerHTML = out.join("");
    box.hidden = false;
    state.searchCursor = -1;
  }

  // ---------- 初始化 ----------
  applyTheme();
  $("#brandSub").textContent = DATA.project_name + " · " + DATA.root;
  $("#footMeta").textContent = "扫描于 " + DATA.generated_at + " · " + DATA.scan_ms + " ms · " +
    DATA.stats.files + " 文件 / " + DATA.stats.gd_files + " 脚本 / " + num(DATA.stats.gd_loc) + " 行";

  const params = new URLSearchParams(location.search);
  const themeParam = params.get("theme");
  if (themeParam === "light" || themeParam === "dark") { state.theme = themeParam; applyTheme(); }

  renderStats();
  renderIssues();
  renderLayers();
  renderTree();
  renderChains();
  renderManifests();

  $$(".tab").forEach((btn) => btn.addEventListener("click", () => switchTab(btn.dataset.tab)));
  $$("[data-open-path]").forEach((btn) => btn.addEventListener("click", () => openPath(btn.dataset.openPath, "drawer")));
  $$("[data-class]").forEach((btn) => btn.addEventListener("click", () => selectClass(btn.dataset.class)));
  $$("[data-dir]").forEach((btn) => btn.addEventListener("click", () => {
    switchTab("tree");
    expandToDir(btn.dataset.dir);
    const row = $('[data-path="' + cssEsc(btn.dataset.dir) + '"]', $("#tree"));
    if (row) $("#tree").scrollTop = Math.max(0, row.offsetTop - 120);
  }));

  const hashTab = (location.hash || "").replace("#", "");
  if (["layers", "tree", "chains", "manifests"].indexOf(hashTab) >= 0) switchTab(hashTab, { silent: true });

  // 深链：?select=类名 / ?q=搜索词 / ?file=路径（便于收藏与截图自查）
  const selectParam = params.get("select");
  if (selectParam && classByName[selectParam]) selectClass(selectParam);
  const fileParam = params.get("file");
  if (fileParam) {
    switchTab("tree", { silent: true });
    expandToDir(fileParam);
    selectTreePath(fileParam);
  }
  const queryParam = params.get("q");
  if (queryParam) { $("#search").value = queryParam; runSearch(queryParam); }

  $("#drawerClose").addEventListener("click", () => { closeDrawer(); clearSelection(); });
  $("#themeToggle").addEventListener("click", toggleTheme);
  $("#rescan").addEventListener("click", () => {
    const btn = $("#rescan");
    btn.textContent = "…";
    fetch("/api/rescan").then(() => location.reload()).catch(() => { btn.textContent = "⟳"; });
  });
  $("#search").addEventListener("input", (e) => runSearch(e.target.value));
  $("#search").addEventListener("keydown", (e) => {
    const rows = $$("#searchResults [data-sr-path]");
    if (e.key === "ArrowDown") { e.preventDefault(); state.searchCursor = Math.min(rows.length - 1, state.searchCursor + 1); }
    else if (e.key === "ArrowUp") { e.preventDefault(); state.searchCursor = Math.max(0, state.searchCursor - 1); }
    else if (e.key === "Enter") { if (rows[state.searchCursor]) rows[state.searchCursor].click(); }
    else if (e.key === "Escape") { $("#searchResults").hidden = true; return; }
    rows.forEach((row, i) => row.classList.toggle("is-cursor", i === state.searchCursor));
  });
  document.addEventListener("click", (e) => { if (!e.target.closest(".search-wrap")) $("#searchResults").hidden = true; });
  document.addEventListener("keydown", (e) => {
    if (e.target.matches("input, textarea")) return;
    if (e.key === "/") { e.preventDefault(); $("#search").focus(); }
    else if (e.key.toLowerCase() === "t") toggleTheme();
    else if (e.key.toLowerCase() === "r") $("#rescan").click();
    else if (e.key === "Escape") { closeDrawer(); clearSelection(); }
  });
  $("#treeExpand").addEventListener("click", () => {
    const walk = (node) => {
      if (node.type !== "dir") return;
      expanded.add(node.path);
      node.children.forEach(walk);
    };
    DATA.tree.children.forEach(walk);
    renderTree();
  });
  $("#treeCollapse").addEventListener("click", () => { expanded.clear(); expanded.add(""); renderTree(); });
  window.addEventListener("resize", () => {
    if (!state.selectedClass || state.tab !== "layers") return;
    const cls = classByName[state.selectedClass];
    if (!cls) return;
    const out = new Set((usesByFile.get(cls.path) || []).filter((c) => c !== cls.name));
    const inn = new Set((DATA.refs[state.selectedClass] || []).map((f) => classOfFile.get(f)).filter(Boolean));
    drawEdges(state.selectedClass, out, inn);
  });
})();
