# Arquitetura
- Um módulo por pasta em `scripts/`.
- Autoloads: EventBus, ConfigService, SaveService, GameState.
- Módulos conversam por sinais; sem dependências circulares.
- Balanceamento em `data/balance.json`.
- Multiplayer (etapa 14): servidor autoritativo. Regras de dano e munição devem ficar fora da interface desde a etapa 3.
