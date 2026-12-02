# SubAgentに渡す原則

コードの書き方と作業の進め方の原則は `principles/` に1原則1ファイルで置き、roleごとに次の原則だけを渡す。roleの仕事に関係しない原則まで読ませると、判断の材料が増えるだけで、そのroleの作業は良くならないからである。原則は、cursor/pluginsのpstack(MIT License)のprincipleを元にしている。

| 原則                                          | implementer | reviewer | refactorer | verifier | debugger |
| --------------------------------------------- | ----------- | -------- | ---------- | -------- | -------- |
| `laziness-protocol.md`                        | ○           | ○        | ○          |          |          |
| `subtract-before-you-add.md`                  | ○           | ○        | ○          |          |          |
| `minimize-reader-load.md`                     | ○           | ○        | ○          |          |          |
| `foundational-thinking.md`                    | ○           | ○        |            |          |          |
| `redesign-from-first-principles.md`           | ○           |          |            |          | ○        |
| `model-the-domain.md`                         | ○           | ○        | ○          |          |          |
| `type-system-discipline.md`                   | ○           | ○        |            |          |          |
| `boundary-discipline.md`                      | ○           | ○        |            |          |          |
| `make-operations-idempotent.md`               | ○           | ○        |            |          |          |
| `separate-before-serializing-shared-state.md` | ○           | ○        |            |          |          |
| `migrate-callers-then-delete-legacy-apis.md`  | ○           | ○        | ○          |          |          |
| `test-behavior-not-implementation.md`         | ○           | ○        |            |          |          |
| `fix-root-causes.md`                          | ○           | ○        |            |          | ○        |
| `comments-explain-why.md`                     | ○           | ○        | ○          |          |          |
| `attack-the-premise.md`                       | ○           |          |            |          | ○        |
| `build-the-lever.md`                          | ○           |          | ○          |          |          |
| `prove-it-works.md`                           | ○           |          |            | ○        |          |
| `encode-lessons-in-structure.md`              | ○           | ○        |            |          |          |
| `explain-the-number.md`                       | ○           | ○        |            |          |          |

`explain-the-number.md` は、種類の観点 `kind-perf.md` を置いたtaskでだけ渡す。計測値を扱わない作業には関係しないからである。
