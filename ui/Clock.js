function format(now, locale, date, military, seconds) {
    const time = (military ? "HH:mm" : "h:mm") + (seconds ? ":ss" : "") + (military ? "" : " AP")
    return locale.toString(now, (date ? "ddd MMM d  " : "") + time)
}
