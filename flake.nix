#===================================================================
# FLAKE PRINCIPAL — NixOS + Home Manager (corregido: FLATE → FLAKE, era typo)
#===================================================================
# Este flake gestiona la configuración completa de dos máquinas:
#   - desktop: PC de sobremesa con GPU NVIDIA y discos NTFS.
#   - notebook: ThinkPad con optimizaciones de batería y Intel.
#
# ESTRUCTURA:
#   nixos/          → Configuración del sistema (NixOS).
#   home-manager/   → Configuración de usuario (Home Manager).
#   ├── hosts/      → Por máquina (desktop, notebook).
#   ├── shared/     → Común a ambas máquinas.
#   ├── modules/    → Módulos funcionales (niri, firefox, opencode...).
#   │   ├── ai-inputs.nix  → (Eliminado — inputs definidos directamente acá).
#   │   └── opencode.nix   → Config de opencode (skills, plugins, MCP).
#   └── config/     → Archivos dotfiles (niri, kitty, neovim, noctalia...).
#===================================================================
{
  description = "Flake NixOS + Home Manager (Desktop & Notebook)";

  #===================================================================
  # INPUTS DEL SISTEMA
  #===================================================================
  # Estos inputs son la base del sistema operativo y no deben
  # modificarse sin verificar compatibilidad.
  #===================================================================
  inputs = {
    # Rama ESTABLE de NixOS (usada como base del sistema).
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # Rama UNSTABLE para paquetes que necesitan versión reciente
    # (niri, neovim, krita, obsidian, vscodium, opencode, etc.).
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Pin SOLO para deepseek-harness (dsh 0.2.2-rc.3, con "Always allow"
    # nativo). Va aparte de nixpkgs-unstable para no arrastrar el resto de
    # los paquetes unstable a un rebuild masivo al actualizar por dsh.
    nixpkgs-dsh.url = "github:NixOS/nixpkgs/2786a2a72088ecf32aea5b3ec52099e6a7cff78f";

    # Pin SOLO para OpenCode: nixpkgs-unstable (31ecbaca, 27-oct) trae 2.1.4,
    # pero oh-my-opencode-slim 3.0.9 exige >= 2.4.3. Este pin de master trae
    # 2.4.4 sin arrastrar niri/krita/obsidian/etc. a un update masivo.
    nixpkgs-opencode.url = "github:NixOS/nixpkgs/a0afafe4d69778808bdfa2164fb44fe1e5f0e84e";

    # Home Manager sincronizado con la rama estable de nixpkgs.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pin del kernel a una revisión específica de nixpkgs.
    # MOTIVO: La GPU NVIDIA serie 570 requiere un kernel específico
    # (6.18.13) para mantener compatibilidad con el driver.
    # No actualizar sin verificar compatibilidad.
    nixpkgs-kernel.url = "github:NixOS/nixpkgs/d756e131ad4cc63b6e0dde373fbae0ce4ce9d683";

    # Noctalia v5 — Wayland shell nativo (bar, launcher, notifs, wallpaper, etc.).
    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
    };
    #===================================================================
    # INPUTS DE SKILLS IA
    #===================================================================
    # Cada input de skill se define directamente aquí (el schema de
    # flake no permite importarlos desde otro archivo).
    #===================================================================

    # NixOS — Skill oficial con documentación completa del sistema.
    nixos-skill = {
      url = "github:marceloeatworld/nixos-ai-skill";
      flake = false;
    };

    # Vercel — Skills de diseño web y buenas prácticas React/Next.js.
    vercel-skills = {
      url = "github:vercel-labs/agent-skills";
      flake = false;
    };

    # Anthropic — Skills oficiales de desarrollo (MCP, testing, frontend).
    anthropic-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };

    # opencode-kit — Skills UI/UX adicionales.
    opencode-kit = {
      url = "github:skeletorflet/opencode-kit";
      flake = false;
    };

    # OPENCODE-6-2026 — Skills de diseño UI/UX.
    opencode-6-2026 = {
      url = "github:mohamednaeem92-max/OPENCODE-6-2026";
      flake = false;
    };

    # TuTiendaWeb — Skills de revisión de diseño UI/UX.
    tutiendaweb-public = {
      url = "github:MaxiAramayo/TuTiendaWeb-public";
      flake = false;
    };

    # oh-my-opencode — Skills de frontend compartidas.
    oh-my-opencode = {
      url = "github:code-yeongyu/oh-my-opencode";
      flake = false;
    };

    # TypeUI — Skills de diseño con paletas y layouts.
    typeui = {
      url = "github:bergside/typeui";
      flake = false;
    };

    # stop-slop — Elimina clichés y marcas de IA de textos.
    stop-slop = {
      url = "github:hardikpandya/stop-slop";
      flake = false;
    };

    # Composio — 1000+ integraciones SaaS como skill + MCP.
    composio-skills = {
      url = "github:composio-community/opencode-skills";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      nixpkgs-kernel,
      home-manager,
      ...
    }@inputs:
    let
      # Arquitectura objetivo (x86_64).
      system = "x86_64-linux";

      # nixpkgs ESTABLE con unfree habilitado.
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      # nixpkgs UNSTABLE con unfree habilitado.
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      #-----------------------------------------------------------------
      # CONFIGURACIONES NixOS
      #-----------------------------------------------------------------
      # Cada entrada importa un archivo host + hardware + shared.
      # Los specialArgs pasan inputs y pkgs-unstable a TODOS los módulos.
      nixosConfigurations = {
        desktop = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs pkgs-unstable; };
          modules = [
            ./nixos/hosts/desktop/configuration.nix
          ];
        };

        notebook = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs pkgs-unstable; };
          modules = [
            ./nixos/hosts/notebook/configuration.nix
          ];
        };
      };

      #-----------------------------------------------------------------
      # CONFIGURACIONES Home Manager
      #-----------------------------------------------------------------
      # Siguen el patrón "necro@hostname" para que el alias
      # "hm-switch" funcione con $HOSTNAME.
      homeConfigurations = {
        "necro@desktop" = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit inputs pkgs-unstable;
            hostname = "desktop";
          };
          modules = [
            ./home-manager/hosts/desktop/default.nix
          ];
        };

        "necro@notebook" = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            inherit inputs pkgs-unstable;
            hostname = "notebook";
          };
          modules = [
            ./home-manager/hosts/notebook/default.nix
          ];
        };
      };
    };
}
