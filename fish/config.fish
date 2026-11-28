#source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
function fish_greeting
end

alias f="fastfetch -c ~/.config/fastfetch/config.jsonc -l ~/.config/fastfetch/logo.txt"
alias p="sudo pacman"
alias y="sudo yay"
alias dexterity="~/.config/screensaver/screen.sh"
alias vim="nvim"

if status is-login
    if test (tty) = "/dev/tty1"
        exec niri --session
    end
end
