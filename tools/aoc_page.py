"""Regenerate static/aoc/index.html with python3 tools/aoc_page.py /path/to/peachq/q."""

import argparse
import csv
import json
import subprocess
from collections import defaultdict
from html import escape
from pathlib import Path, PurePosixPath
from urllib.parse import quote, urlencode


def render_scoreboard(tools):
    with (tools / 'aoc-scoreboard.tsv').open(encoding='utf-8', newline='') as stream:
        reader = csv.DictReader(stream, delimiter='\t')
        years = sorted((column for column in reader.fieldnames if column.isdecimal()), reverse=True)
        repos = sorted(reader, key=lambda row: (-int(row[years[0]] or 0), row['repository'].casefold()))

    headings = '<th scope="col">Repository</th>' + ''.join(
        f'<th scope="col">{year} days</th>' for year in years
    )
    rows = []
    for row in repos:
        repo = escape(row['repository'])
        link = f'<a href="https://github.com/{repo}" target="_blank" rel="noopener noreferrer">{repo}</a>'
        cells = ''.join(f'<td>{escape(row[year])}</td>' for year in years)
        rows.append(f'<tr><th scope="row">{link}</th>{cells}</tr>')
    return '\n'.join([
        '<div class="aoc-table-scroll">',
        f'<table aria-labelledby="aoc-scoreboard"><thead><tr>{headings}</tr></thead><tbody>',
        *rows,
        '</tbody></table>',
        '</div>',
    ])


def load_aoc(peachq, repl_root):
    command = """system "l aoc/aoc.q"
solutions:.aoc.solutions[];
commands:{.aoc.getCode[x`year;x`questionNumber;x`alias]} each solutions;
-1 .j.j (`problems`solutions`commands`refreshed)!(.aoc.problems[];solutions;commands;string .aoc.getRefreshDate[]);
exit 0
"""
    result = subprocess.run(
        [str(peachq.resolve()), '-q'], cwd=repl_root, input=command,
        encoding='utf-8', capture_output=True, check=True,
    )
    if result.stderr:
        raise SystemExit(result.stderr)
    return json.loads(result.stdout)


def solution_cell(solution, command, year, day):
    path = PurePosixPath(solution['filePath'])
    href = f'../repl/files/{quote(path.as_posix())}'
    filename = escape(path.name)
    label = escape(f'{solution["author"]}, {year} Day {day} source')
    link = (f'<a href="{href}" aria-label="{label}" target="_blank" '
            f'rel="noopener noreferrer">{filename}</a>')
    title = f'{solution["author"]} {year} Day {day}'
    params = urlencode({
        'code': 'system "l aoc/aoc.q";\n' + command,
        'autorun': '1',
        'title': title,
    })
    run_url = escape(f'../repl?{params}')
    run_label = escape(f'Run {title} in the PeachQ REPL')
    run = (f'<a href="{run_url}" aria-label="{run_label}" title="{run_label}" target="_blank" '
           'rel="noopener noreferrer"><span aria-hidden="true">▶</span></a>')
    return f'<td><div class="aoc-solution-links">{link}{run}</div></td>'


def load_community(tools):
    entries = defaultdict(list)
    with (tools / 'aoc-community.tsv').open(encoding='utf-8', newline='') as stream:
        for row in csv.DictReader(stream, delimiter='\t'):
            entries[int(row['year']), int(row['day'])].append(row)
    return entries


def community_link(row, show_author=False):
    path = PurePosixPath(row['path'])
    href = f'https://github.com/{row["repository"]}/blob/{row["revision"]}/{quote(path.as_posix())}'
    label = f'{row["author"]}, {row["year"]} Day {row["day"]} source'
    name = f'{row["author"]} · {path.name}' if show_author else path.name
    return (f'<a href="{escape(href)}" aria-label="{escape(label)}" target="_blank" '
            f'rel="noopener noreferrer">{escape(name)}</a>')


def render_solutions(problems, solutions, commands, community):
    days = defaultdict(set)
    problem_by_day = {}
    for problem in problems:
        year, day = problem['year'], problem['questionNumber']
        days[year].add(day)
        problem_by_day[year, day] = problem

    authors = defaultdict(dict)
    entries = {}
    for solution, command in zip(solutions, commands, strict=True):
        year, day, alias = (solution[key] for key in ('year', 'questionNumber', 'alias'))
        days[year].add(day)
        authors[year][alias] = solution['author']
        entries[year, day, alias] = solution, command

    for year, day in community:
        days[year].add(day)

    sections = []
    for year in sorted(days, reverse=True):
        aliases = sorted(authors[year], key=lambda alias: authors[year][alias].casefold())
        headings = '<th scope="col">Puzzle</th><th scope="col">Description</th>' + ''.join(
            f'<th scope="col">{escape(authors[year][alias])}</th>' for alias in aliases
        )
        linked_authors = {row['author'] for day in days[year] for row in community.get((year, day), ())}
        if 'adotsch' in linked_authors:
            headings += '<th scope="col">adotsch</th>'
        if linked_authors - {'adotsch'}:
            headings += '<th scope="col">More solutions</th>'
        rows = []
        for day in sorted(days[year]):
            problem = problem_by_day.get((year, day))
            url = problem['url'] if problem else f'https://adventofcode.com/{year}/day/{day}'
            puzzle = f'<a href="{escape(url)}">Day {day}</a>'
            description = escape(problem['description']) if problem else ''
            cells = [f'<th scope="row">{puzzle}</th>', f'<td>{description}</td>']
            for alias in aliases:
                entry = entries.get((year, day, alias))
                cells.append(solution_cell(*entry, year, day) if entry else '<td>–</td>')
            linked = community.get((year, day), ())
            if 'adotsch' in linked_authors:
                cells.append('<td>' + next((community_link(row) for row in linked if row['author'] == 'adotsch'), '–') + '</td>')
            if linked_authors - {'adotsch'}:
                links = [community_link(row, show_author=True) for row in linked if row['author'] != 'adotsch']
                cells.append('<td>' + ('<br>'.join(links) or '–') + '</td>')
            rows.append(f'<tr id="aoc-{year}-{day}">' + ''.join(cells) + '</tr>')
        sections.extend([
            f'<h3 id="aoc-{year}">{year}</h3>',
            '<div class="aoc-table-scroll">',
            f'<table aria-labelledby="aoc-{year}"><thead><tr>{headings}</tr></thead><tbody>',
            *rows,
            '</tbody></table>',
            '</div>',
        ])
    return '\n'.join(sections)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('peachq', type=Path, help='path to the PeachQ q executable')
    args = parser.parse_args()
    tools = Path(__file__).resolve().parent
    static = tools.parent / 'static'
    aoc = load_aoc(args.peachq, static / 'repl/files')
    community = load_community(tools)
    approaches = {
        'adotsch': 'Parses each draw into a dictionary keyed by colour.',
        'Cillian Reilly': 'Groups the counts by colour and takes each maximum first.',
        'Sean Ang': 'Turns each draw into a vector and evaluates the resulting expression.',
    }
    featured = '\n'.join(
        f'<li>{community_link(row, show_author=True)}. {escape(approaches[row["author"]])}</li>'
        for row in community[2023, 2]
    )
    template = (tools / 'aoc-page.html').read_text(encoding='utf-8')
    page = (template.replace('@@SCOREBOARD@@', render_scoreboard(tools))
            .replace('@@SOLUTIONS@@', render_solutions(aoc['problems'], aoc['solutions'], aoc['commands'], community))
            .replace('@@FEATURED@@', featured)
            .replace('@@REFRESHED@@', escape(aoc['refreshed'].replace('.', '-'))))
    (static / 'aoc/index.html').write_text(page, encoding='utf-8')


if __name__ == '__main__':
    main()
