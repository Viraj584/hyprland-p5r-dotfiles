# Persona 5 Royal • PHANTOM EDITION — Fish Shell Prompt & Greeting
# Loaded automatically only while desktop-active points to p5r-phantom

set -g fish_color_normal fafafa
set -g fish_color_command f7c948
set -g fish_color_keyword e60012 --bold
set -g fish_color_param ebe6e8
set -g fish_color_quote 00d4ff
set -g fish_color_redirection e6005c --bold
set -g fish_color_error ff3b4a --bold
set -g fish_color_comment 695e66 --italics
set -g fish_color_autosuggestion 6e626a
set -g fish_color_selection --background=e60012 fafafa

function fish_prompt
    set -l last_status $status
    set -l bg_red (set_color -b e60012 fafafa --bold)
    set -l bg_ink (set_color -b 16131a f7c948 --bold)
    set -l bg_mag (set_color -b e6005c fafafa --bold)
    set -l reset (set_color normal)

    echo -n "$bg_red ★ PHANTOM $reset"
    echo -n (set_color -b 16131a e60012)""
    echo -n "$bg_ink "(prompt_pwd)" $reset"

    set -l branch (git symbolic-ref --short HEAD 2>/dev/null)
    if test -n "$branch"
        echo -n (set_color -b e6005c 16131a)""
        echo -n "$bg_mag ✦ $branch $reset"
        echo -n (set_color e6005c)"$reset "
    else
        echo -n (set_color 16131a)"$reset "
    end

    if test $last_status -ne 0
        echo -n (set_color e60012 --bold)"[✕ $last_status] "$reset
    end
end

function fish_greeting
    if command -q fastfetch
        fastfetch --config "$HOME/.local/share/p5r-phantom/fastfetch.jsonc"
    end
end
