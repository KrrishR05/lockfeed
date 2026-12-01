// Vercel Web Analytics only exists on the Vercel copy of this site.
(() => {
  if (!location.hostname.endsWith(".vercel.app")) return;
  window.va = window.va || function () { (window.vaq = window.vaq || []).push(arguments); };
  const tag = document.createElement("script");
  tag.defer = true;
  tag.src = "/_vercel/insights/script.js";
  document.head.append(tag);
})();

// In-app browsers (Instagram, Facebook) can stall on Play web links, so Android goes straight to the Play Store app.
(() => {
  if (!/Android/i.test(navigator.userAgent)) return;
  const web = "https://play.google.com/store/apps/details?id=com.lockfeed.myapp";
  const tag = "&referrer=utm_source%3Dwebsite%26utm_medium%3Dsite%26utm_campaign%3Dlaunch";
  const intent = "intent://details?id=com.lockfeed.myapp" + tag + "#Intent;scheme=market;package=com.android.vending;" +
    "S.browser_fallback_url=" + encodeURIComponent(web + tag) + ";end";
  const links = document.querySelectorAll('a[href^="' + web + '"]');
  links.forEach((a) => { a.href = intent; });

  if (!/Instagram|FBAN|FBAV/i.test(navigator.userAgent)) return;
  const main = document.querySelector("a.btn:not(.small)");
  if (!main) return;
  const hint = document.createElement("p");
  hint.className = "open-hint";
  hint.textContent = "Not opening? Tap ⋮ at the top and choose Open in Chrome.";
  main.after(hint);
})();

// Tiny version of the app's unlock gate: answer right to "unlock Instagram".
(() => {
  const year = document.getElementById("year");
  if (year) year.textContent = new Date().getFullYear();

  const screen = document.getElementById("demo");
  if (!screen) return;

  const questions = [
    { q: "Which planet is known as the Red Planet?", o: ["Venus", "Mars", "Jupiter", "Saturn"], a: 1, e: "Iron oxide dust gives Mars its red colour." },
    { q: "What is 17 × 6?", o: ["96", "102", "112", "106"], a: 1, e: "17 × 6 = 60 + 42 = 102." },
    { q: "In Python, what does print(\"ab\" * 3) show?", o: ["ab3", "ababab", "Error", "ab ab ab"], a: 1, e: "Multiplying a string repeats it." },
    { q: "Article 21A of the Indian Constitution is about…", o: ["Right to life", "Right to education", "Right to privacy", "Freedom of speech"], a: 1, e: "It was added by the 86th Amendment in 2002." },
    { q: "Which organelle is the 'powerhouse of the cell'?", o: ["Ribosome", "Golgi body", "Mitochondrion", "Lysosome"], a: 2, e: "Mitochondria make most of the cell's ATP." },
    { q: "Choose the synonym of 'Frugal'.", o: ["Wasteful", "Thrifty", "Generous", "Rich"], a: 1, e: "Frugal means careful with money." },
  ];

  // The demo's starting markup, kept as nodes so a restart never parses HTML strings.
  const template = Array.from(screen.childNodes, (n) => n.cloneNode(true));
  let el = {};
  let order = [];
  let misses = 0;

  function bind() {
    el = {
      q: document.getElementById("demo-q"),
      opts: document.getElementById("demo-opts"),
      fb: document.getElementById("demo-feedback"),
      dots: document.getElementById("demo-dots"),
    };
  }

  function shuffled() {
    return questions.map((_, i) => i).sort(() => Math.random() - 0.5);
  }

  function renderDots() {
    el.dots.replaceChildren();
    for (let i = 0; i < 3; i++) {
      const d = document.createElement("span");
      d.className = "dot" + (i < misses ? " miss" : "");
      el.dots.appendChild(d);
    }
    const t = document.createElement("span");
    t.textContent = misses ? `${misses}/3 missed` : "3 tries before a free pass";
    el.dots.appendChild(t);
  }

  function ask() {
    if (!order.length) order = shuffled();
    const item = questions[order.shift()];
    el.q.textContent = item.q;
    el.opts.replaceChildren();
    el.fb.textContent = "Answer right to unlock. Try it!";
    item.o.forEach((text, i) => {
      const b = document.createElement("button");
      b.className = "opt";
      b.type = "button";
      const badge = document.createElement("b");
      badge.textContent = "ABCD"[i];
      const label = document.createElement("span");
      label.textContent = text;
      b.append(badge, label);
      b.addEventListener("click", () => choose(item, i));
      el.opts.appendChild(b);
    });
    renderDots();
  }

  function choose(item, i) {
    const buttons = [...el.opts.children];
    buttons.forEach((b) => (b.disabled = true));
    buttons[item.a].classList.add("right");
    if (i === item.a) {
      setTimeout(() => unlocked("Unlocked!", "Great focus. Enjoy your app."), 650);
      return;
    }
    buttons[i].classList.add("wrong");
    misses++;
    renderDots();
    if (misses >= 3) {
      setTimeout(() => unlocked("Unlocked anyway", "You still learned 3 new answers."), 1100);
      return;
    }
    el.fb.replaceChildren();
    const msg = document.createElement("span");
    msg.textContent = `Not quite. ${item.e} `;
    const next = document.createElement("button");
    next.className = "btn small";
    next.type = "button";
    next.textContent = "Try another";
    next.addEventListener("click", ask);
    el.fb.append(msg, next);
  }

  function unlocked(title, body) {
    screen.replaceChildren();
    const box = document.createElement("div");
    box.className = "earned";
    const img = document.createElement("img");
    img.className = "lock";
    img.src = "/assets/logo.png";
    img.alt = "";
    img.width = 96;
    img.height = 100;
    box.append(img, document.createElement("h3"), document.createElement("p"));
    box.querySelector("h3").textContent = title;
    box.querySelector("p").textContent = body;
    const again = document.createElement("button");
    again.className = "btn small";
    again.type = "button";
    again.textContent = "Play again";
    again.addEventListener("click", start);
    box.appendChild(again);
    screen.appendChild(box);
  }

  function start() {
    screen.replaceChildren(...template.map((n) => n.cloneNode(true)));
    misses = 0;
    bind();
    ask();
  }

  start();
})();
