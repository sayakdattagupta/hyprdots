pragma Singleton
import Quickshell
import Quickshell.Hyprland
import qs.common

// starts programs through Hyprland, so they are not children of the shell and survive its restart
Singleton {
    readonly property string root: Quickshell.shellPath("..").replace(/\/shell\/\.\.$/, "")

    function lua(text: string): string {
        return '"' + text.replace(/[\\"]/g, "\\$&").replace(/\n/g, "\\n").replace(/\r/g, "\\r") + '"'
    }
    function quote(word: string): string { return "'" + word.replace(/'/g, "'\\''") + "'" }

    function command(words: var, folder: string): void {
        let line = words.map(quote).join(" ")
        if (folder) line = "cd " + quote(folder) + " && exec " + line
        Hyprland.dispatch("hl.dsp.exec_cmd(" + lua(line) + ")")
    }
    function script(name: string, ...args): void { command([root + "/bin/" + name, ...args], "") }
    function terminal(words: var, folder: string): void {
        command([Theme.t.terminal ?? "alacritty", "-e", ...words], folder)
    }
}
