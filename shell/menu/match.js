.pragma library

// all letters in order, better when they are together or start a word
function match(needle, hay) {
    let at = 0, points = 0, last = -2
    for (const c of needle) {
        const i = hay.indexOf(c, at)
        if (i < 0) return -1
        points += i === last + 1 ? 8 : 1
        if (i === 0 || " -_./".includes(hay[i - 1])) points += 6
        last = i; at = i + 1
    }
    return points - hay.length * 0.05 + (hay.startsWith(needle) ? 20 : hay.includes(needle) ? 10 : 0)
}
