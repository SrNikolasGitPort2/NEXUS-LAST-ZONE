# Progresso
**Versão 1.5:** céu procedural, tom de cor, brilho, água e vegetação animadas, partículas macias, clarão de tiro, sons de tiro em camadas, reverberação, passos por superfície, resolução automática.

**Abertura:** marca Sr Naiko e título do jogo (toque para pular).

**Etapa atual:** 14 e 15 (aguardando teste no aparelho)

## Implementado
- Etapas 1 a 5: aprovadas pelo dono no Android.
- Etapas 6 e 7: partida e bots (sem retorno de teste).
- Etapa 8: parede, plataforma, rampa, barreira, pré-visualização, custo, limite, durabilidade.

- Etapa 9: 6 personagens, 5 acessórios, seleção com prévia salva, bots variados. Modelos são provisórios (blocos).

- Etapa 10: sons de movimento, coleta, cura, construção, zona e vitória; vento; partículas; tremor de câmera.

- Etapa 11: menu completo, perfil, histórico, missões, passe, loja com créditos do jogo, coleção, ajustes, direção do dano.

- Etapa 12: editor de controles (posição, tamanho, opacidade), sensibilidade na mira.

- Etapa 13: 5 perfis gráficos, contador de FPS, pooling de efeitos, malhas compartilhadas, occlusion culling, bots distantes simplificados. Ganho ainda não medido no aparelho.

- Etapa 14 (parcial): arena em rede local com anfitrião autoritativo. Faltam internet, matchmaking, equipes, zona, loot, reconexão com estado e predição no cliente.
- Etapa 15 (parcial): ícone, preset Android, workflow de APK de teste.

## Testes
- GitHub Actions passou com a versão enviada em 10/12/2026.
- Validação de estrutura (Python): passou.
- Testes GDScript: ainda não executados.

## Limitações
- Bots não constroem. Peças não caem quando o apoio é destruído.

## Pendente
- Completar 14 e 15, assinatura de release, build de PC, auditoria. Modelos 3D com esqueleto e texturas. Preset de APK. Multiplayer exige servidor.
