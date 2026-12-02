/* Alt-F "modern" theme: collapsible side menu, top bar fallback, tooltips, bookmarks.
 * Provides the same functions as dull/dull.js (menuSetup, popUp/popDown,
 * addbookmark/rmbookmark/rmall), which the CGI pages call. */

if (self.name != "nav")
	try { top.document.title = "(" + location.hostname + ") Alt-F " + document.title } catch (e) {}

var SB_WIDE = "232,*", SB_NARROW = "60,*", SB_FULL = "*,0"

/* colour scheme: "auto" (follow the system), "light" or "dark"; kept per browser */
var SCHEMES = ["auto", "light", "dark"]

function getScheme() {
	var m = store("altf-scheme")
	return SCHEMES.indexOf(m) >= 0 ? m : "auto"
}

function applyScheme(doc, m) {
	try {
		if (m == "auto") doc.documentElement.removeAttribute("data-scheme")
		else doc.documentElement.setAttribute("data-scheme", m)
		var b = doc.querySelectorAll(".scheme")
		for (var i = 0; i < b.length; i++) {
			b[i].setAttribute("data-m", m)
			b[i].title = "Colours: " + m + " (click to change)"
			var l = b[i].querySelector(".lbl")
			if (l) l.textContent = "Theme: " + m.charAt(0).toUpperCase() + m.slice(1)
		}
	} catch (e) {}
}

function cycleScheme() {
	var m = SCHEMES[(SCHEMES.indexOf(getScheme()) + 1) % SCHEMES.length]
	store("altf-scheme", m)
	applyScheme(document, m)
	try { applyScheme(parent.nav.document, m) } catch (e) {}
	try { applyScheme(parent.content.document, m) } catch (e) {}
	return false
}

function schemeButton(withLabel) {
	return '<button type="button" class="scheme" onclick="return cycleScheme()">' +
		ico("sun", "ico-sun") + ico("moon", "ico-moon") + ico("auto", "ico-auto") +
		(withLabel ? '<span class="lbl"></span>' : '') + '</button>'
}

applyScheme(document, getScheme())	/* before the page is drawn: no flash */

function isMobile() {
	try { return top.innerWidth < 760 } catch (e) { return false }
}

var ICON = {
	Status: '<path d="M22 12h-4l-3 9L9 3l-3 9H2"/>',
	Setup: '<path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6"/>',
	Disk: '<path d="M22 12H2M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.8 4H7.2a2 2 0 0 0-1.7 1.1zM6 16h.01M10 16h.01"/>',
	Services: '<rect x="2" y="3" width="20" height="8" rx="2"/><rect x="2" y="13" width="20" height="8" rx="2"/><path d="M6 7h.01M6 17h.01"/>',
	Packages: '<path d="M21 8 12 3 3 8v8l9 5 9-5zM3 8l9 5 9-5M12 13v8"/>',
	System: '<rect x="5" y="5" width="14" height="14" rx="2"/><rect x="9" y="9" width="6" height="6"/><path d="M9 2v3M15 2v3M9 19v3M15 19v3M2 9h3M2 15h3M19 9h3M19 15h3"/>',
	Shortcuts: '<path d="m12 2 3.1 6.3 6.9 1-5 4.9 1.2 6.8-6.2-3.2L5.8 21 7 14.2 2 9.3l6.9-1z"/>',
	Logout: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9"/>',
	menu: '<path d="M3 6h18M3 12h18M3 18h18"/>',
	chev: '<path d="m9 18 6-6-6-6"/>',
	sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
	moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3 7 7 0 0 0 21 12.8z"/>',
	auto: '<rect x="2" y="3" width="20" height="14" rx="2"/><path d="M8 21h8M12 17v4"/>',
	other: '<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>'
}

function ico(name, cl) {
	return '<svg class="ico' + (cl ? ' ' + cl : '') + '" viewBox="0 0 24 24" aria-hidden="true">' +
		(ICON[name] || ICON.other) + '</svg>'
}

function esc(s) {
	return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;")
}

function store(k, v) {
	try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v) } catch (e) {}
	return null
}

/* sm.url may carry extra attributes (the Shortcuts actions: '"" onclick="..."'),
 * so it is inserted as is, like the classic theme does */
function link(url, inner, cl, target) {
	return '<a href="' + url + '"' + (target ? ' target="' + target + '"' : '') +
		(cl ? ' class="' + cl + '"' : '') + '>' + inner + '</a>'
}

/* --- side menu (nav frame) --- */

function setCols(c) {
	try { var fs = top.document.getElementById("altf"); if (fs) fs.cols = c } catch (e) {}
}

function sbGroup(obj) {
	var items = "", acts = "", sm, sc = obj.label == "Shortcuts", after = false
	while ((sm = obj.smenu.shift())) {
		if (sm.item == "<hr>") { after = true; continue }
		if (sc && !after)
			acts += '<li class="act">' + link(sm.url, esc(sm.item), "", "content") + '</li>'
		else
			items += '<li>' + link(sm.url, esc(sm.item), "", "content") + '</li>'
	}
	if (sc)
		items = (items || '<li class="empty">No shortcuts yet</li>') + '<li class="sep"></li>' + acts
	return '<div class="grp" data-g="' + esc(obj.label) + '">' +
		'<button type="button" class="grp-h" title="' + esc(obj.label) + '" onclick="grpToggle(this.parentNode)">' +
		ico(obj.label) + '<span class="lbl">' + esc(obj.label) + '</span>' + ico("chev", "chev") +
		'</button><ul class="grp-b">' + items + '</ul></div>'
}

function sbBuild() {
	var host = (typeof altfHost != "undefined" && altfHost) ? altfHost : location.hostname
	var h = "", groups = "", sc = "", foot = "", obj
	while ((obj = menu.shift())) {
		if (typeof (obj.url) != "undefined") {
			var it = link(obj.url, ico(obj.label) + '<span class="lbl">' + esc(obj.label) + '</span>',
				"top-it", "content")
			if (obj.label == "Logout") foot += it
			else h += it
		} else if (obj.label == "Shortcuts")
			sc = sbGroup(obj)
		else
			groups += sbGroup(obj)
	}
	document.body.innerHTML =
		'<div class="sb-head"><button type="button" class="sb-toggle" title="Collapse/expand menu" onclick="sbToggle()">' +
		ico("menu") + '</button><div class="sb-brand"><b>Alt-F</b><span>' + esc(host) + '</span></div></div>' +
		'<nav class="sb-nav">' + h + groups + '<div class="sb-sep"></div>' + sc + '</nav>' +
		'<div class="sb-foot">' + schemeButton(true) + foot + '</div>'
	applyScheme(document, getScheme())

	var open = (store("altf-open") || "Setup").split(",")
	var g = document.querySelectorAll(".grp")
	for (var i = 0; i < g.length; i++)
		if (open.indexOf(g[i].getAttribute("data-g")) >= 0) g[i].className += " open"

	/* on a phone the menu is a drawer: icons only, or the whole screen while open */
	if (isMobile()) {
		document.body.classList.add("mobile")
		sbCollapse(true, false)
	} else
		sbCollapse(store("altf-collapsed") == "1", false)

	document.body.onclick = function (ev) {
		var a = ev.target.closest ? ev.target.closest("a") : null
		if (!a) return
		if (!a.getAttribute("onclick")) markActive(a)
		if (document.body.classList.contains("mobile")) sbCollapse(true, false)
	}
	try { altfActive(parent.content.location) } catch (e) {}
}

function sbCollapse(narrow, save) {
	var b = document.body.classList
	var mobile = b.contains("mobile")
	if (narrow) b.add("collapsed"); else b.remove("collapsed")
	setCols(narrow ? SB_NARROW : (mobile ? SB_FULL : SB_WIDE))
	if (save && !mobile) store("altf-collapsed", narrow ? "1" : "0")
}

function sbToggle() {
	sbCollapse(!document.body.classList.contains("collapsed"), true)
}

function grpToggle(g) {
	if (document.body.classList.contains("collapsed")) {
		sbCollapse(false, true)
		g.classList.add("open")
	} else
		g.classList.toggle("open")
	var o = [], all = document.querySelectorAll(".grp.open")
	for (var i = 0; i < all.length; i++) o.push(all[i].getAttribute("data-g"))
	store("altf-open", o.join(","))
}

function markActive(a) {
	var all = document.querySelectorAll(".sb-nav a.active, .sb-foot a.active")
	for (var i = 0; i < all.length; i++) all[i].classList.remove("active")
	a.classList.add("active")
	var g = a.closest ? a.closest(".grp") : null
	if (g) g.classList.add("open")
}

/* called by every page loaded in the content frame */
function altfActive(loc) {
	var page = loc.pathname.replace(/.*\//, "")
	if (!page) return
	var a = document.querySelectorAll(".sb-nav a, .sb-foot a"), best = null
	for (var i = 0; i < a.length; i++) {
		if (a[i].getAttribute("onclick")) continue
		var p = a[i].pathname ? a[i].pathname.replace(/.*\//, "") : ""
		if (p != page) continue
		if (!best || a[i].search == loc.search) best = a[i]
	}
	if (best) markActive(best)	/* sub-pages keep their section highlighted */
}

/* --- top bar (content pages, only when the side menu is disabled) --- */

function topBuild() {
	var h = '<div class="topbar"><span class="tb-brand">Alt-F</span><ul class="tb-menu">', obj, sm, out = ""
	while ((obj = menu.shift())) {
		if (typeof (obj.url) != "undefined") {
			if (obj.label == "Logout")
				out = '<a href="' + obj.url + '">' + esc(obj.label) + '</a>'
			else
				h += '<li>' + link(obj.url, esc(obj.label)) + '</li>'
			continue
		}
		h += '<li class="tb-grp"><a href="#" onclick="return false">' + esc(obj.label) + ' &#9662;</a><ul>'
		while ((sm = obj.smenu.shift()))
			h += sm.item == "<hr>" ? '<li class="sep"></li>' : '<li>' + link(sm.url, esc(sm.item)) + '</li>'
		h += '</ul></li>'
	}
	document.write(h + '</ul><div class="tb-right">' + schemeButton(false) + out + '</div></div>')
	applyScheme(document, getScheme())
}

function menuSetup(where, display) {
	if (where == "side") {
		if (display == "no") { setCols("0,*"); return }
		if (document.body) sbBuild()
		else document.addEventListener("DOMContentLoaded", sbBuild)
		return
	}
	if (display == "no") return
	/* the side menu already shows everything: no duplicate menu on top */
	var side = true
	try { side = (self != top && top.document.getElementById("altf") != null) } catch (e) { side = false }
	if (side && !(typeof altfSideMenu != "undefined" && altfSideMenu == "no")) return
	topBuild()
}

if (self.name == "content")
	document.addEventListener("DOMContentLoaded", function () {
		try { if (parent.nav && parent.nav.altfActive) parent.nav.altfActive(location) } catch (e) {}
	})

/* --- tooltips --- */

var stat_id, stat_ev

function popDown(id) {
	if (stat_id)
		clearTimeout(stat_id)
	stat_id = null
	document.getElementById(id).style.visibility = "hidden"
}

function popUp(ev, id) {
	if (stat_id)
		clearTimeout(stat_id)
	stat_ev = ev
	stat_id = id
	setTimeout(iPopUp, 600)
}

function iPopUp() {
	if (!stat_id)
		return

	var obj = document.getElementById(stat_id)
	stat_id = null

	var w = obj.offsetWidth, h = obj.offsetHeight
	var y = stat_ev.pageY + 18
	var x = stat_ev.pageX - w / 4

	if (x + w > window.innerWidth + window.pageXOffset - 8)
		x = window.innerWidth + window.pageXOffset - w - 8
	if (x < 4)
		x = 4
	if (y + h > window.innerHeight + window.pageYOffset)
		y = stat_ev.pageY - h - 12

	obj.style.left = x + 'px'
	obj.style.top = y + 'px'
	obj.style.visibility = "visible"
}

/* --- bookmarks (Shortcuts menu) --- */

function commonbookmark() {
	var title, url
	try {
		var x = parent.content.document.embedf
		title = x.ifname.value
		url = x.ifsrc.value
	} catch (err) {
		title = parent.content.document.title
		url = parent.content.document.location.pathname
	}
	return title + "&url=" + encodeURIComponent(url)
}

function addbookmark() {
	parent.content.document.location.assign("/cgi-bin/bookmark.cgi?add=" + commonbookmark())
	return false
}

function rmbookmark() {
	parent.content.document.location.assign("/cgi-bin/bookmark.cgi?rm=" + commonbookmark())
	return false
}

function rmall() {
	var url
	try {
		url = parent.content.document.embedf.ifsrc.value
	} catch (err) {
		url = parent.content.document.location.pathname
	}
	parent.content.document.location.assign("/cgi-bin/bookmark.cgi?rm=all&url=" + url)
	return false
}
