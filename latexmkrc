$pdf_mode = 4;
$lualatex = 'lualatex -interaction=nonstopmode -halt-on-error -file-line-error %O %S';
$out_dir = 'build';
@default_files = ('izziyah.tex');
ensure_path('TEXINPUTS', './latex//');
