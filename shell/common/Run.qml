pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import qs.common

// starts programs through Hyprland, so they are not children of the shell and survive its restart
Singleton {
    id: run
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

    // a terminal for one task. It floats on top, or the settings would cover the question for the password
    function task(words: var): void {
        const name = Theme.t.terminal ?? "alacritty"
        command([name, ...(/alacritty$/.test(name) ? ["--class", "hyprdots-task"] : []), "-e", ...words], "")
    }

    // runs a script and calls done(worked, last line it printed). input goes to its stdin
    function job(words: var, input: string, done: var): void {
        worker.createObject(run, { command: [root + "/bin/" + words[0], ...words.slice(1).map(String)], input: input, done: done, running: true })
    }
    Component {
        id: worker
        Process {
            id: process
            property string input
            property var done
            property string said
            stdinEnabled: true
            onStarted: { write(input + "\n"); stdinEnabled = false }
            stdout: StdioCollector { id: out }
            stderr: StdioCollector { id: err }
            onExited: code => Qt.callLater(() => {
                const lines = (code === 0 ? out.text : err.text || out.text).split("\n").filter(l => l.trim())
                if (process.done) process.done(code === 0, code === 0 ? out.text : lines[lines.length - 1] ?? "That did not work")
                process.destroy()
            })
        }
    }
}
