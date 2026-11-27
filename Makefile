.ONESHELL:
.PHONY: all add amend beautiful beautiful-other beautiful-py beautiful-toml black build canonicalize clean commit commit-version dist echo isort jacobus jacobus-other jacobus-py jacobus-toml make-datahold out py311 py312 py313 py314 py315 pypi pyproject-fmt rebase reset ruff test toml-sorted upload version
SHELL := /bin/zsh

all: beautiful commit-version

add:
	git add -A;

amend: add
	git commit --amend --no-edit;

beautiful: beautiful-other beautiful-py beautiful-toml

beautiful-other: jacobus-other
	rm -f setup.cfg
	touch setup.cfg

beautiful-py: jacobus-py ruff

beautiful-toml: canonicalize toml-sorted pyproject-fmt

black: make-datahold
	conda run -n make-datahold pip install 'black<26,>=24.5' >/dev/null;
	conda run -n make-datahold black --line-length=79 . ;

build: beautiful make-datahold
	conda run -n make-datahold pip install 'build<2,>=1.3' >/dev/null;
	conda run -n make-datahold python -m build;

canonicalize: make-datahold
	conda run -n make-datahold pip install -e make/canonicalize;
	conda run -n make-datahold python -m canonicalize -- .;

clean:
	rm -fr 'dist/';
	rm -fr 'out/';

commit: add
	git commit --allow-empty $(PARAMS);

commit-version: add make-datahold
	conda run -n make-datahold pip install 'toml-get<2,>=1.1' >/dev/null;
	git commit --allow-empty "$$(conda run -n make-datahold python -m toml_get @make/toml-get.txt)";

dist: clean build

echo:
	echo $(PARAMS);

isort: make-datahold
	conda run -n make-datahold pip install 'isort<7,>=6.0' >/dev/null;
	conda run -n make-datahold isort . ;

jacobus: jacobus-other jacobus-py jacobus-toml

jacobus-other: make-datahold
	conda run -n make-datahold pip install 'jacobus<3,>=2.5' >/dev/null;
	conda run -n make-datahold python -m jacobus @make/jacobus-empty.txt;
	cat make/manifest.txt >> MANIFEST.in;
	conda run -n make-datahold python -m jacobus @make/jacobus-sort.txt;
	conda run -n make-datahold python -m jacobus @make/jacobus-other-indent.txt;

jacobus-py: make-datahold
	conda run -n make-datahold pip install 'jacobus<3,>=2.5' >/dev/null;
	conda run -n make-datahold python -m jacobus @make/jacobus-py.txt;

jacobus-toml: make-datahold
	conda run -n make-datahold pip install 'jacobus<3,>=2.5' >/dev/null;
	conda run -n make-datahold python -m jacobus @make/jacobus-toml.txt;

make-datahold:
	conda run -n base python make/env.py --python=3.11 -- make-datahold;

out:
	mkdir -p dist/out/;

py311:
	conda run -n base python make/env.py --python=3.11 -- py311;

py312:
	conda run -n base python make/env.py --python=3.12 -- py312;

py313:
	conda run -n base python make/env.py --python=3.13 -- py313;

py314:
	conda run -n base python make/env.py --python=3.14 -- py314;

py315:
	conda run -n base python make/env.py --python=3.15 -- py315;

pypi: dist upload

pyproject-fmt: make-datahold
	conda run -n make-datahold pip install "pyproject-fmt<3,>=2.30";
	conda run -n make-datahold pyproject-fmt pyproject.toml >/dev/null 2>/dev/null || conda run -n make-datahold pyproject-fmt --check pyproject.toml;
	conda run -n make-datahold pyproject-fmt make/canonicalize/pyproject.toml >/dev/null 2>/dev/null || conda run -n make-datahold pyproject-fmt --check pyproject.toml;

rebase:
	git rebase --empty=drop --interactive $(PARAMS);

reset:
	git reset HEAD~1;

ruff: make-datahold out
	conda run -n make-datahold python -m pip install "ruff<1,>=0.14";
	conda run -n make-datahold ruff check --fix . ;
	conda run -n make-datahold ruff format . ;

test: dist make-datahold out
	conda run -n make-datahold pip install "style-checker<0.3,>=0.2.20";
	conda run -n py311 python -m style_checker -- "**/*.py" > dist/out/style_checker_out.txt 2> dist/out/style_checker_err.txt || true;
	conda run -n base python make/env.py test_datahold_mypy --python=3.11 --recreate >/dev/null;
	conda run -n test_datahold_mypy pip install dist/*.tar.gz >/dev/null;
	conda run -n test_datahold_mypy python run_introspection.py > dist/out/introspection_out.txt 2> dist/out/introspection_err.txt || true;
	conda run -n test_datahold_mypy pip install "mypy<3,>=2.4" >/dev/null;
	conda run -n test_datahold_mypy python -m mypy --exclude build --exclude dist --exclude make --strict . > dist/out/mypy_dir_out.txt 2> dist/out/mypy_dir_err.txt || true;
	conda run -n test_datahold_mypy python -m mypy --strict -p datahold > dist/out/mypy_pkg_out.txt 2> dist/out/mypy_pkg_err.txt || true;
	conda run -n py311 pip install "mypy<3,>=2.4";
	conda run -n py311 python -m mypy --strict make > dist/out/mypy_make_out.txt 2> dist/out/mypy_make_err.txt || true;
	conda run -n base python make/env.py test_datahold_tests --python=3.11 --recreate >/dev/null;
	conda run -n test_datahold_tests pip install dist/*.tar.gz >/dev/null;
	conda run -n test_datahold_tests python run_tests.py > dist/out/tests_out.txt 2> dist/out/tests_err.txt || true;
	zip -r dist/out.zip dist/out;

toml-sorted: make-datahold
	conda run -n make-datahold pip install 'toml-sorted<3,>=2.2' >/dev/null;
	conda run -n make-datahold python -m toml_sorted -- '**/*.toml';
	conda run -n make-datahold python -m toml_sorted @make/toml-sorted-pyproject.txt;
	conda run -n make-datahold python -m toml_sorted @make/toml-sorted-all.txt;

upload: make-datahold
	conda run -n make-datahold pip install 'twine<7,>=5.2' >/dev/null;
	conda run -n make-datahold twine upload 'dist/*';

version: all pypi
