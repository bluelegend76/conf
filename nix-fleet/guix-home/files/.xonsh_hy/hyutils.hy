;; ~/.xonsh_hy/hyutils.hy
(import xonsh.built_ins [XSH])

(defn shell-alias [name]
  "Decorator: register a function as a Xonsh alias."
  (fn [f] (setv (get XSH.aliases name) f) f))

(defn sh [#* cmd]
  "Run a command, return captured stdout as str."
  (XSH.subproc_captured_stdout (list cmd)))

;; example:
(defn [(shell-alias "hello")] hello [args]
  (print "hello from Hy:" args))
