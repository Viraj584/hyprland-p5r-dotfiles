source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
function fish_greeting
	 pokemon-colorscripts -r --no-title
end


alias papi="yay"


# Added by Antigravity CLI installer
set -gx PATH "/home/chivda/.local/bin" $PATH

# Hermes Agent command
fish_add_path "$HOME/.local/bin"

# kilo
fish_add_path /home/chivda/.kilo/bin

# kimi-code
fish_add_path -g "/home/chivda/.kimi-code/bin"

# Persona 5 Royal Phantom Edition prompt & fastfetch greeting (active only on phantom profile)
if test (readlink -f "$HOME/.local/share/desktop-active" 2>/dev/null) = "$HOME/.local/share/p5r-phantom"
    source "$HOME/.local/share/p5r-phantom/phantom.fish"
end
