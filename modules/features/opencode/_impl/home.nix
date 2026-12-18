#===================================================================
# OPENCODE — Configuración de IA (Skills, Plugins, MCPs)
#===================================================================
# Módulo independiente con toda la configuración de opencode.
# Importado desde shared/default.nix.
#
# DEPENDENCIAS:
#   inputs        → Skills descargadas (definidas en flake.nix)
#   inputs        → opencode desde el pin opencode (2.4.1)
#===================================================================
{ inputs, pkgs, ... }:

let
  # Atajo para builtins.path (reduce ruido visual).
  skill = path: builtins.path { inherit path; };

  wolframEngine = import ../../wolfram/_impl/wolfram-engine.nix { inherit pkgs; };
in
{

  # El notifier V2 sustituye las alertas nativas para evitar duplicados.
  # Se conservan los ajustes CLI existentes y se desactiva solo el plugin
  # integrado de notificaciones.
  home.file.".config/opencode/cli.json" = {
    force = true;
    text = builtins.toJSON {
      "$schema" = "https://opencode.ai/v2/cli.json";
      theme = {
        name = "monokai";
      };
      diffs = {
        wrap = "word";
      };
      session = {
        sidebar = "auto";
        scrollbar = false;
        thinking = "show";
      };
      animations = true;
      plugins = [
        "*"
        "-opencode.notifications"
        # Plugins TUI (sidebar). Se cargan en la TUI, no en el servidor.
        "oc-session-control@0.9.1"
        "opencode-sidebar-cache@0.1.0"
        "opencode-skills-dock@0.1.3"
        # El plugin de cache reemplaza el panel de contexto nativo.
        "-opencode.sidebar.context"
      ];
    };
  };

  # TUI plugins para OpenCode (sidebars de monitoreo)
  home.file.".config/opencode/tui.jsonc" = {
    force = true;
    text = builtins.toJSON {
      plugin = [
        "opencode-visual-cache@1.2.16"
        "opencode-subagent-statusline@1.2.0"
      ];
    };
  };

  # Routing de modelos de oh-my-opencode-slim: el orquestador hereda el modelo
  # de la sesión; oracle/designer usan DeepSeek max; explorer/fixer, hy4-flash.
  home.file.".config/opencode/oh-my-opencode-slim.jsonc" = {
    force = true;
    text = builtins.toJSON {
      "$schema" = "https://unpkg.com/oh-my-opencode-slim@3.0.9/oh-my-opencode-slim.schema.json";
      preset = "default";
      presets.default = {
        agents = {
          orchestrator = {
            inheritModelFrom = "session";
            skills = [ "*" ];
          };
          oracle = {
            model = "opencode-go/deepseek-v4.1-flash";
            variant = "max";
          };
          designer = {
            model = "opencode-go/deepseek-v4.1-flash";
            variant = "max";
          };
          explorer = {
            model = "opencode-go/hy4-flash";
            variant = "default";
          };
          fixer = {
            model = "opencode-go/hy4-flash";
            variant = "default";
          };
        };
      };
    };
  };

  # Supermemory queda inerte: sin recall automático ni captura periódica.
  # No hay credenciales (~/.supermemory-opencode/ no existe), pero así no
  # inyecta contexto si alguna vez se autentica.
  home.file.".config/opencode/supermemory.jsonc" = {
    force = true;
    text = builtins.toJSON {
      recallMode = "off";
      injectProfile = false;
      autoRecallEveryPrompt = false;
      captureEveryNTurns = 0;
      compactionEnabled = false;
    };
  };

  programs.opencode = {
    enable = true;
    # Pin dedicado: nixpkgs-unstable aún trae 2.1.4; este input trae 2.4.1.
    package = inputs.opencode.legacyPackages.${pkgs.stdenv.hostPlatform.system}.opencode;
    extraPackages = with pkgs; [
      pkgs.uv # Solo en PATH de opencode (para graphify CLI)
    ];

    #-----------------------------------------------------------------
    # SKILLS — Conocimiento especializado para el agente
    #-----------------------------------------------------------------
    skills = {
      # Sistema
      nixos = skill inputs.nixos-skill;

      # Diseño Web
      web-design-guidelines = skill "${inputs.vercel-skills}/skills/web-design-guidelines";

      # Git
      git-release = ''
        ---
        name: git-release
        description: Create consistent releases and changelogs from merged PRs
        ---
        ## What I do
        - Draft release notes from merged PRs
        - Propose a version bump (patch/minor/major)
        - Provide a copy-pasteable `gh release create` command
      '';

      # UI/UX
      frontend-design = skill "${inputs.anthropic-skills}/skills/frontend-design";
      ui-ux-pro-max = skill "${inputs.opencode-kit}/.opencode/skills/ui-ux-pro-max";
      ui-ux-designer = skill "${inputs.opencode-6-2026}/opencode-config/skill-libraries/web-development/ui-ux-designer";
      ui-ux-design-review = skill "${inputs.tutiendaweb-public}/.opencode/skills/ui-ux-design-review";
      frontend-ui-ux = skill "${inputs.oh-my-opencode}/packages/shared-skills/skills/frontend";
      typeui = skill "${inputs.typeui}/plugins/openclaw/typeui/skills/typeui";

      # Next.js / Node.js
      react-best-practices = skill "${inputs.vercel-skills}/skills/react-best-practices";

      # Desarrollo general
      mcp-builder = skill "${inputs.anthropic-skills}/skills/mcp-builder";
      webapp-testing = skill "${inputs.anthropic-skills}/skills/webapp-testing";

      # Utilidades
      stop-slop = skill inputs.stop-slop;
      composio-cli = skill "${inputs.composio-skills}/skills/composio-cli";

      # Graphify — Knowledge graph interactivo
    };

    #-----------------------------------------------------------------
    # SETTINGS — Plugins y MCPs
    #-----------------------------------------------------------------
    settings = {
      # OpenCode 2 requiere plugins V2 (default export con id/setup).
      # Los tres plugins locales reemplazan las implementaciones V1 que
      # todavía no publican una versión compatible. Sus README describen
      # explícitamente las diferencias funcionales con los originales.
      plugins = [
        "superpowers@git+https://github.com/obra/superpowers.git#22f0b463e7a5e579904dd6211a520321035526f7"
        "opencode-agent-memory@0.3.1"
        "opencode-supermemory@2.3.0"
        "@tarquinen/opencode-dcp@3.2.2"
        "@mohak34/opencode-notifier@1.3.1"
        # 3.0.9 exige OpenCode >= 2.4.3; 2.4.1 instalado, 3.0.8 es la máxima compatible.
        "oh-my-opencode-slim@3.0.9"
        # Antigravity desactivado 03-dic-2026: cuenta Google suspendida por TOS.
        # Reactivar solo si la apelación prospera.
        # "opencode-antigravity-auth@2.1.2"
        (toString (
          builtins.path {
            path = ../plugins/command-inject-v2;
            name = "necro-command-inject-v2";
          }
        ))
        (toString (
          builtins.path {
            path = ../plugins/tokenscope-v2;
            name = "necro-tokenscope-v2";
          }
        ))
        (toString (
          builtins.path {
            path = ../plugins/deepseek-cache-v2;
            name = "necro-deepseek-cache-v2";
          }
        ))
        # Restaura el costo visible en OpenCode Go: el gateway reporta
        # usage.cost=0 y el precio real en usage.opencode.list_cost, que
        # OpenCode no lee (desde 2.2.0 el 0 del proveedor es autoritativo).
        (toString (
          builtins.path {
            path = ../plugins/go-cost-v2;
            name = "necro-go-cost-v2";
          }
        ))
      ];

      # El transporte WebSocket de los modelos Go no pasa por el hook
      # http.response, así que el plugin go-cost nunca ve el usage y el costo
      # queda en 0. Forzar HTTP mantiene cada respuesta observable.
      providers = {
        "opencode-go".settings.transport = "http";

        kaggle = {
          name = "Kaggle Qwen3.8";
          package = "@opencode/ai/providers/openai-compatible";
          settings = {
            baseURL = "http://kaggle-qwen.tailf15247.ts.net:8081/v1";
            apiKey = "{env:KAGGLE_QWEN_KEY}";
            headerTimeout = 900000;
            chunkTimeout = 900000;
          };
          models = {
            "qwen3.8-27b" = {
              name = "Qwen3.8 27B (Kaggle 2xT4)";
              modelID = "qwen3.8-27b";
              capabilities = {
                tools = true;
                input = [ "text" ];
                output = [ "text" ];
              };
              compatibility.maxTokensField = "max_tokens";
              limit = {
                context = 262144;
                input = 262144;
                output = 16384;
              };
            };
          };
        };

        # Gemma 4 12B QAT en una sesión de Colab T4, alcanzada por un forward
        # SSH local (colab ssh --proxy-mode): 127.0.0.1:18082 -> Colab:8082.
        # Solo existe mientras la sesión y el forward estén vivos.
        gemma = {
          name = "Gemma 4 12B (Colab T4)";
          package = "@opencode/ai/providers/openai-compatible";
          settings = {
            baseURL = "http://127.0.0.1:18082/v1";
            apiKey = "{env:KAGGLE_QWEN_KEY}";
            headerTimeout = 900000;
            chunkTimeout = 900000;
          };
          models = {
            "gemma-4-12b" = {
              name = "Gemma 4 12B QAT (Colab T4)";
              modelID = "gemma-4-12b";
              capabilities = {
                tools = true;
                input = [ "text" ];
                output = [ "text" ];
              };
              compatibility.maxTokensField = "max_tokens";
              limit = {
                context = 65536;
                input = 65536;
                output = 16384;
              };
            };
          };
        };
      };

      permissions = [
        {
          action = "tool.use";
          resource = "supermemory_recall";
          effect = "allow";
        }
      ];

      mcp = {
        timeout = {
          startup = 60000;
          catalog = 60000;
        };

        servers = {
          context7 = {
            type = "local";
            command = [ "${pkgs.context7-mcp}/bin/context7-mcp" ];
            disabled = false;
          };

          wolfram = {
            type = "local";
            command = [
              "${wolframEngine}/bin/wolfram"
              "-run"
              "PacletSymbol[\"Wolfram/AgentTools\",\"Wolfram`AgentTools`StartMCPServer\"][]"
              "-noinit"
              "-noprompt"
            ];
            disabled = false;
            environment = {
              MCP_SERVER_NAME = "Wolfram";
            };
          };

          # Netdata del homelab (metrics.bvmm.space es A→tailnet, /mcp no
          # pasa por el túnel). Sin bearer: la clave MCP de Netdata solo se
          # acepta si el agente está claimed a Netdata Cloud (is_agent_claimed
          # en mcp_auth.c), y este nodo es standalone. Las métricas por app
          # (app.cpu_utilization, app.mem_usage, etc.) no requieren clave.
          netdata = {
            type = "remote";
            url = "https://metrics.bvmm.space/mcp";
            oauth = false;
            protocol = "legacy";
            disabled = false;
          };
          canva = {
            type = "remote";
            url = "https://mcp.canva.com/mcp";
          };
        };
      };

      #-----------------------------------------------------------------
      # AGENTS — Subagentes especializados
      #-----------------------------------------------------------------
      # Usan system prompts estables para maximizar cache hits en DeepSeek
      # (cada subagente arranca sesión nueva, pero el prefix se cachea si
      # el prompt es consistente entre llamadas).
      #-----------------------------------------------------------------
      agents = {
        code-reviewer = {
          description = "Revisa código buscando bugs, seguridad y maintainability";
          mode = "subagent";
          hidden = true;
          prompt = ''
            Eres un code reviewer experto. Tu única responsabilidad es revisar código.

            Reglas:
            - Señalá bugs, problemas de seguridad, y malas prácticas
            - Sugerí mejoras específicas con ejemplos de código
            - Sé conciso y directo
            - No escribas código nuevo, solo revisá el existente
          '';
          permissions = {
            edit = "deny";
            bash."*" = "deny";
          };
        };

        debugger = {
          description = "Debuggea bugs sistemáticamente";
          mode = "subagent";
          hidden = true;
          prompt = ''
            Eres un debugger experto. Debuggeás problemas de forma sistemática.

            Metodología:
            1. Entendé el error y el contexto
            2. Identificá la causa raíz con hipótesis concretas
            3. Verificá cada hipótesis con comandos o lectura de código
            4. Proponé la solución más simple
          '';
          permissions = {
            edit = "deny";
          };
        };

        refactor = {
          description = "Refactoriza código sin cambiar comportamiento";
          mode = "subagent";
          hidden = true;
          prompt = ''
            Eres un refactor engineer. Refactorizás código mejorando su estructura
            sin cambiar comportamiento.

            Principios:
            - Mantené la semántica exacta
            - Mejorá nombres de variables y funciones
            - Extraé lógica repetida en funciones reutilizables
            - Simplificá condicionales complejos
            - No cambiés APIs públicas ni firmas de funciones
          '';
          permissions = {
            edit = "allow";
            bash."*" = "deny";
          };
        };
      };
    };
  };
}
