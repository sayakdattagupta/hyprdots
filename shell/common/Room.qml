pragma Singleton
import QtQuick
import Quickshell

// how wide something may get (it says how wide it would like to be with "want"): as wide as the setting or list around it (whatever has a "room"), without what stands beside it in a row
Singleton {
    function of(item: var): real {
        let p = item.parent, beside = 0
        if (p?.isRow === true)
            for (const c of p.children) if (c !== item && c.visible) beside += (c.want ?? c.width) + p.spacing
        while (p && p.room === undefined) p = p.parent
        return p ? Math.max(80, p.room - beside) : 100000
    }
}
