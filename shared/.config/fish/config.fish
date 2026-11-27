set -gx PNPM_HOME "$HOME/.local/share/pnpm"

set -l base_paths "$HOME/.local/bin" "$HOME/bin"

for node_bin in $PNPM_HOME/nodejs/*/bin
    if test -d "$node_bin"
        set -a base_paths "$node_bin"
    end
end

if type -q npm
    set -l npm_prefix (npm config get prefix 2>/dev/null)
    if test -n "$npm_prefix"
        set -a base_paths "$npm_prefix/bin"
    end
end

for path_entry in $base_paths
    set -gx PATH (string match -v -e $path_entry $PATH)
end

set -gx PATH $base_paths $PATH
set -gx PI_CODING_AGENT_DIR "$HOME/.config/pi"

if not set -q __ETC_PROFILE_NIX_SOURCED
    if test -f /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
        source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
    else if test -f "$HOME/.nix-profile/etc/profile.d/nix.fish"
        source "$HOME/.nix-profile/etc/profile.d/nix.fish"
    end
end

if status is-interactive
    # Commands to run in interactive sessions can go here
    fish_add_path $HOME/.opencode/bin
    fish_add_path /usr/local/cuda/bin
    fish_add_path $HOME/.npm-global/bin
    fish_add_path $HOME/local-arch/ai/llama.cpp/build/bin
    fish_add_path /usr/lib/node_modules/.bin
    fish_add_path $HOME/.cargo/bin
    fish_add_path -U /opt/cuda/bin
    set -Ux CUDAToolkit_ROOT /opt/cuda
    set -Ux CUDA_PATH /opt/cuda

    set -gx PATH (string match -v -e /sbin $PATH | string match -v -e /usr/sbin)

    set -gx DOCKER_BUILDKIT 1
    set -gx LD_LIBRARY_PATH $LD_LIBRARY_PATH /opt/cuda/lib64
    set -gx EDITOR nvim
    # Do not override TERM; TUI apps need terminal-specific capabilities.
    # Inherit from terminal/tmux instead (xterm-256color, tmux-256color, wezterm, etc.).
    if not set -q TERM; or test -z "$TERM"
        set -gx TERM xterm-256color
    end
    set -gx LLAMACPP_BASE_URL http://127.0.0.1:8080/v1
    set -gx LLAMACPP_API_KEY noop
    if not set -q SSH_CONNECTION; and not set -q DISPLAY
        set -gx DISPLAY :0
    end

    # --- SSH Agent ---
    set -l runtime_dir (string trim -r -c / "$XDG_RUNTIME_DIR")
    set -l ssh_agent_socket
    if test -z "$runtime_dir"
        set ssh_agent_socket "/tmp/ssh-agent-$USER.sock"
    else
        set ssh_agent_socket "$runtime_dir/ssh-agent.socket"
    end

    if not ssh-add -l >/dev/null 2>&1
        set -gx SSH_AUTH_SOCK "$ssh_agent_socket"
    end

    if not ssh-add -l >/dev/null 2>&1
        command rm -f "$ssh_agent_socket"
        set -l agent_output (ssh-agent -c -a "$ssh_agent_socket" 2>/dev/null)
        if test -n "$agent_output"
            eval "$agent_output"
        else
            set -gx SSH_AUTH_SOCK "$ssh_agent_socket"
        end
    end

    if not set -q SSH_CONNECTION
        for key in ~/.ssh/*
            if test -f "$key"
                and not string match -q "*.pub" "$key"
                and not string match -q ".pub" (string sub -l 4 (basename "$key"))
                and not string match -q "known_hosts*" "$key"
                and not string match -q "config" "$key"
                set -l key_fp (ssh-keygen -lf "$key" 2>/dev/null | awk '{print $2}')
                if not ssh-add -l 2>/dev/null | grep -q "$key_fp"
                    ssh-add "$key" 2>/dev/null
                end
            end
        end
    end

    if type -q fastfetch
        fastfetch --structure-disabled Display:DE:WM:WMTheme:Theme:Icons:Font:Cursor
    end

    if type -q starship
        starship init fish | source
    end
end

# function npm
#     echo "⚠️  Use pnpm instead! (npm is disabled in shell)"
#     echo "   Run: pnpm \$argv"
#     return 1
# end


set -l nix_state_home "$HOME/.local/state"
if set -q XDG_STATE_HOME; and test -n "$XDG_STATE_HOME"
    set nix_state_home "$XDG_STATE_HOME"
end
for nix_bin in /nix/var/nix/profiles/default/bin "$HOME/.nix-profile/bin" "$nix_state_home/nix/profile/bin"
    if test -d "$nix_bin"
        fish_add_path --path --prepend --move "$nix_bin"
    end
end
