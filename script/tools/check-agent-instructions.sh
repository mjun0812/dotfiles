#!/usr/bin/env zsh
# 4エージェントのglobal指示で、共通の行の更新漏れを検査する。
# SubAgentの節を除く各行は、4ファイルすべてにあるか、1ファイルだけにあるかのどちらかとする。
# 2〜3ファイルにだけある行は、共通の行を一部のファイルでしか直していないとみなす。共通の行は並び順も揃える。
# SubAgentの節は、エージェントごとに仕組みが違い、一部のエージェントだけが同じ行を持つので対象から外す。

set -u

cd "${0:A:h:h:h}/config/ai-agents" || exit 1

awk '
    FNR == 1 { skip = 0 }
    /^## / { skip = ($0 == "## SubAgent") }
    skip || $0 == "" { next }
    {
        lines[FILENAME, ++n[FILENAME]] = $0
        if (!seen[FILENAME, $0]++) {
            count[$0]++
            holders[$0] = holders[$0] " " FILENAME
        }
    }
    END {
        total = ARGC - 1
        for (line in count) {
            if (count[line] != 1 && count[line] != total) {
                printf "一部のファイルにだけある行 (%s ):\n  %s\n", holders[line], line
                bad = 1
            }
        }
        for (i = 1; i <= total; i++) {
            common = ""
            for (j = 1; j <= n[ARGV[i]]; j++) {
                line = lines[ARGV[i], j]
                if (count[line] == total) common = common "\n" line
            }
            if (i == 1) {
                first = common
            } else if (common != first) {
                printf "共通の行の並び順が %s と違う: %s\n", ARGV[1], ARGV[i]
                bad = 1
            }
        }
        exit bad
    }
' claude/CLAUDE.md codex/AGENTS.md opencode/AGENTS.md gemini/GEMINI.md >&2
