    // >>> NACU 13-status-chip: outside temperature and date over CarPlay (1)
    // NAC UNCHAINED, private part. Feature 03 hides this panel (opacity 0) while CarPlay fills the screen; this small
    // square is a neighbour of the panel, not its child, so it stays, in the empty place of CarPlay's own side bar.
    // It takes no touches. Shown only while the panel is hidden. The uninstaller removes this block.
    Item {
        id: nacu13
        parent: idLWHDScreenUILogicZ5.parent
        x: 18; y: 522; z: 1; width: 122; height: 84
        visible: idLWHDScreenUILogicZ5.nacu03Hidden === true && on && (nacu13Temp.text !== "" || nacu13Date.text !== "")
        property bool on: true
        property string words: ""
        property string lang: ""
        // the languages of the NAC; the one in use is found by the NAC's own words for the seven days of the week
        property var langs: ["ru_RU", "en_GB", "fr_FR", "de_DE", "es_ES", "it_IT", "pt_PT", "pt_BR", "nl_NL", "pl_PL", "cs_CZ", "sk_SK", "hu_HU", "ro_RO", "bg_BG", "uk_UA", "hr_HR", "sl_SI", "sr_RS", "sr_Latn_RS", "el_GR", "tr_TR", "da_DK", "nb_NO", "nn_NO", "sv_SE", "fi_FI", "et_EE", "lv_LV", "lt_LT", "ar_SA", "he_IL", "fa_IR", "ko_KR", "ja_JP", "zh_CN", "zh_TW", "id_ID", "ms_MY", "th_TH", "vi_VN"]
        property var days: ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        function log(text) { console.log("NACU13 " + text) }
        function dayOf(i) { return qsTranslate("NAVIGATION_3080", "hmi_1250_Label_MainItem." + days[i]) }
        function findLang() {
            var w = [], i
            for (i = 0; i < 7; i++) w.push(dayOf(i).toLowerCase())
            if (w.join() === words) return
            words = w.join(); lang = match(w)
        }
        function match(w) {
            var i, k, best = 0, found = ""
            for (k = 0; k < langs.length && best < 7; k++) {
                var l = Qt.locale(langs[k]), hit = 0
                for (i = 0; i < 7; i++) if (w[i] === l.standaloneDayName((i + 1) % 7, Locale.LongFormat).toLowerCase() || w[i] === l.dayName((i + 1) % 7, Locale.LongFormat).toLowerCase()) hit++
                if (hit > best) { best = hit; found = langs[k] }
            }
            if (best < 4) found = ""
            log("language " + (found === "" ? "not found, the month is shown as a number" : found) + " by " + best + " of 7 days: " + w.join())
            return found
        }
        // the outside temperature as the NAC itself writes it in this panel: the first label with a number in its group
        // (the group's own data object is not known out here)
        function value(item, deep) {
            if (item.visible === true && typeof item.text === "string" && /^[+\-\u2212]?\s*[0-9]+([.,][0-9]+)?$/.test(item.text.trim())) return item
            for (var i = 0; deep < 6 && item.children && i < item.children.length; i++) {
                var v = value(item.children[i], deep + 1)
                if (v) return v
            }
            return null
        }
        // the switch: SHOW=0 in the config takes the square away within seconds, SHOW=1 brings it back; no reboot
        function look() {
            var r = new XMLHttpRequest()
            r.onreadystatechange = function() {
                if (r.readyState !== XMLHttpRequest.DONE) return
                var o = !/^[ \t]*SHOW=0/m.test(r.responseText)
                if (o !== nacu13.on) { nacu13.on = o; log("switched " + (o ? "on" : "off")) }
            }
            try { r.open("GET", "file:///opt/nac-unchained/features/13-status-chip/config"); r.send() } catch (e) {}
        }
        function show() {
            var t = "", s = ""
            try {
                var g = groupTemperature.item, v = g ? value(g, 0) : null
                if (v) t = "" + v.text + "\u00b0"
            } catch (e1) { if (nacu13Temp.why !== "" + e1) { nacu13Temp.why = "" + e1; log("temperature: " + e1) } }
            try {
                var now = new Date(), d = parseInt(timeHandler.day, 10), m = parseInt(timeHandler.month, 10), i = days.indexOf(("" + timeHandler.curentWeekDay).split(".").pop())
                if (!(d >= 1 && d <= 31 && m >= 1 && m <= 12)) { d = now.getDate(); m = now.getMonth() + 1 }
                if (i < 0) i = (now.getDay() + 6) % 7
                findLang()
                if (lang === "") s = dayOf(i).substring(0, 3) + " " + (d < 10 ? "0" : "") + d + "." + (m < 10 ? "0" : "") + m
                else {
                    var l = Qt.locale(lang)
                    s = l.dayName((i + 1) % 7, Locale.ShortFormat).replace(".", "") + " " + d + " " + l.monthName(m - 1, Locale.ShortFormat).replace(".", "")
                }
                if (timeHandler.isTimeAvalaible === false && now.getFullYear() < 2026) s = ""     // the clock is not set yet
            } catch (e2) { if (nacu13Date.why !== "" + e2) { nacu13Date.why = "" + e2; log("date: " + e2) } }
            if (nacu13Temp.text !== t || nacu13Date.text !== s) { nacu13Temp.text = t; nacu13Date.text = s; log("shows '" + t + "' '" + s + "'") }
        }
        Rectangle { anchors.fill: parent; radius: 16; color: "#101216"; opacity: 0.72 }
        Text {
            id: nacu13Temp
            property string why: ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: nacu13Date.text === "" ? 18 : 4
            color: "#ffffff"; font.pixelSize: 38; font.family: Style.ambiance.font_2
        }
        Text {
            id: nacu13Date
            property string why: ""
            width: parent.width - 10; anchors.horizontalCenter: parent.horizontalCenter
            y: nacu13Temp.text === "" ? 28 : 53
            horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 12
            color: "#d8dde4"; font.pixelSize: 21; font.family: Style.ambiance.font_2
        }
        Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if (idLWHDScreenUILogicZ5.nacu03Hidden === true) nacu13.look(); if (nacu13.on) nacu13.show() } }
        Component.onCompleted: log("block loaded; timeHandler " + typeof timeHandler)
    }
    // <<< NACU 13-status-chip
