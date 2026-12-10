/ Load from the REPL root or the website's static/repl/files directory.
.aoc.root:system"cd"
.aoc.aoc:("JJS**";enlist "\t")0:hsym `$.aoc.root,"/aoc/catalogue.tsv"

.aoc.scoreboard:{[]
    totals:0!select days:count distinct questionNumber by alias,year:`$string year from .aoc.aoc;
    years:desc distinct totals[`year];
    pivot:exec years!(0^(year!days) years) by alias from totals;
    flip (enlist[`alias]!enlist key pivot),flip value pivot
 }

.aoc.problems:{[numbers]
    rows:("JJ*";enlist "\t")0:hsym `$.aoc.root,"/aoc/problems.tsv";
    rows:update url:{[y;n] "https://adventofcode.com/",string[y],"/day/",string n}'[year;questionNumber] from rows;
    if[(::)~numbers;:rows];
    latest:max rows[`year];
    matches:select from rows where year=latest,questionNumber in numbers;
    if[(type numbers) in -4 -5 -6 -7h;
        if[0=count matches;'"Unknown AoC problem"];
        :first matches[`description]];
    matches
 }

.aoc.authors:(`mkst`anton)!("Mark Street";"Anton Dovzhenko");

/ @desc List the bundled solution files and authors.
/ @eg select from .aoc.solutions[] where year=2026
.aoc.solutions:{[]
    select year,questionNumber,alias,author:.aoc.authors alias,filePath:urlOrPath from .aoc.aoc
 }

/ @desc Return the date the bundled AoC snapshot was refreshed.
/ @eg .aoc.getRefreshDate[]
.aoc.getRefreshDate:{[] 2026.12.08}

/ @desc Return the q commands to show and load a bundled solution.
/ @eg -1 .aoc.getCode[2026;1;`anton]
.aoc.getCode:{[year;questionNumber;alias]
    rows:?[.aoc.aoc;((=;`year;year);(=;`questionNumber;questionNumber);(=;`alias;enlist alias));0b;()];
    if[1<>count rows;'"Unknown or ambiguous AoC solution"];
    row:first rows;
    filePath:row`urlOrPath;
    commands:"-1 \"\\n\" sv read0 hsym `$\"",filePath,"\";\nsystem \"l ",filePath,"\";";
    if[0=count row`codeLines;:commands];
    commands,"\n",row`codeLines
 }
