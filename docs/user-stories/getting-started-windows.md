---
file_format: mystnb
kernelspec:
  name: python3
  display_name: Python 3
---

# Getting started with IMAS on Windows

:::{admonition} Who is this for?
:class: note
**You** are a physicist or engineer who is new to IMAS, or who has used it only on a Linux
cluster, and you work on a Windows laptop.

**You want** to install the IMAS Python tools on your own laptop, without administrator rights
or a Linux machine, **so that** you can open, write and plot IMAS data locally.

**This page** takes you from a laptop without Python to a working environment with IMAS-Python,
IDStools and SimDB, a first IDS written and read back, and a plot of a real scenario
simulation. It takes about 20 minutes.
:::

## Background

IMAS data is described by the **Data Dictionary** as **IDSs** (for example `core_profiles`
or `equilibrium`), stored in **data entries** that are identified by a **URI** such as
`imas:hdf5?path=./my_run`. If these words are new, read {doc}`../background/what-is-imas`
first.

All the Python tools of IMAS are published on PyPI with Windows support:

| Package | What it does | On Windows |
| --- | --- | --- |
| `imas-python` | Read, write and convert IMAS data in Python | Pure Python |
| `imas-core` | The Access Layer library that reads and writes data files | Native Windows wheels, installed with `imas-python` |
| `imas-idstools` | Command-line tools to list, print and plot IMAS data | Pure Python |
| `imas-simdb` | Client for simulation databases | Pure Python |

What you can open depends on the storage backend:

| Data | pip install (this page) | conda-forge install |
| --- | --- | --- |
| netCDF files (`.nc`) | Yes | Yes |
| IMAS HDF5 data entries (`imas:hdf5?path=...`) | Yes | Yes |
| Remote data through UDA (`imas://<server>:<port>/uda?...`) | No | Yes |
| MDSplus data entries (`imas:mdsplus?...`) | No | No |

MDSplus data entries must be converted to HDF5 on a machine that supports MDSplus, for
example with `imas convert <mdsplus-uri> 4.1.1 "imas:hdf5?path=..."`, before you copy them to
your laptop.

## How IMAS addresses it

The recommended route is Python from python.org, a virtual environment, and one `pip install`
command. It needs no administrator rights and covers local HDF5 and netCDF data, which is what
most users need. If you need to read remote data through UDA, use the
{ref}`conda-forge route <windows-conda>` instead.

### Step 1: Install Python

If you already have Python 3.11 or newer from python.org, skip this step. To check, open
**Command Prompt** and type `py --list`.

1. Download the **Windows installer (64-bit)** of
   [Python 3.12.10](https://www.python.org/downloads/release/python-31210/), the last 3.12
   release that comes with a Windows installer. Python 3.11 or 3.13 also work: replace `3.12`
   by your version in the commands below.
2. Run it. Leave **Install launcher for all users** unticked if it asks for administrator
   rights, and keep **tcl/tk and IDLE** ticked: IDStools needs it to open plot windows.
3. Click **Install Now**. Python installs in your user folder.

### Step 2: Create an environment and install the tools

A virtual environment is an isolated set of packages, so IMAS never conflicts with other Python
tools on your laptop. In **Command Prompt**:

```bat
py -3.12 -m venv %USERPROFILE%\imas-venv
%USERPROFILE%\imas-venv\Scripts\activate.bat
python -m pip install --upgrade pip
pip install "imas-python[netcdf,xarray]" matplotlib imas-idstools imas-simdb pyreadline3
```

:::{note}
`pyreadline3` works around a Windows bug in IMAS-Python 2.3.1: without it, every `imas`
command stops with `No module named 'readline'`. It is not needed once a newer IMAS-Python
release is out.
:::

Your prompt now starts with `(imas-venv)`. Run the `activate.bat` line again each time you open
a new Command Prompt. Use Command Prompt rather than PowerShell: PowerShell may refuse to run the
activation script, depending on the script policy of your laptop.

### Step 3: Check the installation

```bat
imas version
```

You should see something like this (versions may be newer):

```text
IMAS-Python version:                2.3.1
Default data dictionary version:    4.1.1
Available data dictionary versions: 3.22.0, ..., 4.0.0, 4.1.0, 4.1.1
Access Layer core version:          5.7.4
```

The last line shows that IMAS-Core is installed and working.

Then create a working folder:

```bat
mkdir %USERPROFILE%\imas-work
cd %USERPROFILE%\imas-work
```

Prefer a local folder like this one over a cloud-synced folder (such as a OneDrive-synced
Documents or Desktop): syncing can interfere with data files while they are open.

## Quick example

The code below runs as it is: paste each block into a `.py` file in your working folder and run
it with `python <file>.py`, or type it in `python` or a Jupyter notebook.

```{code-cell} python
:tags: [remove-cell]
# keep IMAS-Python's informational log messages out of the rendered page
import os
os.environ["IMAS_LOGLEVEL"] = "WARNING"
```

### Write your first IDS

Fill a `core_profiles` IDS with a mock electron temperature profile at two times, and save it
both as a netCDF file and as an HDF5 data entry (a folder):

```{code-cell} python
import numpy as np
import imas

# Create an empty core_profiles IDS, using the latest Data Dictionary
cp = imas.IDSFactory().core_profiles()

# Every IDS must say how time is stored; "homogeneous" means one shared time axis
cp.ids_properties.homogeneous_time = imas.ids_defs.IDS_TIME_MODE_HOMOGENEOUS
cp.ids_properties.comment = "My first IDS"
cp.time = [0.0, 1.0]

# One radial profile per time point
rho = np.linspace(0, 1, 21)
cp.profiles_1d.resize(len(cp.time))
for i, t in enumerate(cp.time):
    profile = cp.profiles_1d[i]
    profile.grid.rho_tor_norm = rho
    profile.electrons.temperature = 5e3 * (1 + t) * (1 - rho**2)

with imas.DBEntry("my_first.nc", "w") as entry:
    entry.put(cp)
with imas.DBEntry("imas:hdf5?path=my_first_hdf5", "w") as entry:
    entry.put(cp)
```

Look at the result from the command line, with IMAS-Python and IDStools. Both accept the `.nc`
file or the `imas:hdf5?path=my_first_hdf5` URI:

```bat
imas print my_first.nc core_profiles
idslist -u my_first.nc
```

### Read it back and plot it

Every field carries its metadata (units, documentation, coordinates) from the Data Dictionary:

```{code-cell} python
import matplotlib.pyplot as plt

with imas.DBEntry("imas:hdf5?path=my_first_hdf5", "r") as entry:
    cp = entry.get("core_profiles")

te = cp.profiles_1d[1].electrons.temperature
print(cp.ids_properties.comment, "| units:", te.metadata.units)

for profile, t in zip(cp.profiles_1d, cp.time):
    plt.plot(profile.grid.rho_tor_norm, profile.electrons.temperature, label=f"t = {t} s")
plt.xlabel("rho_tor_norm")
plt.ylabel(f"T_e [{te.metadata.units}]")
plt.legend()
plt.show()
```

### Open a real scenario simulation

The [open-imas community on Zenodo](https://zenodo.org/communities/open-imas/) publishes example
datasets as netCDF files. Download a scenario simulation (14 MB) and list its IDSs:

```bat
curl.exe --ssl-revoke-best-effort -L -O https://zenodo.org/records/17062700/files/iter_scenario_53298_seq1_DD4.nc
idslist -u iter_scenario_53298_seq1_DD4.nc
```

```{code-cell} python
:tags: [remove-cell]
# the build copies the file fetched by scripts/fetch_data.sh, or downloads it with Python
import os, shutil, urllib.request
name = "iter_scenario_53298_seq1_DD4.nc"
cached = os.path.join(os.environ.get("IMAS_DOCS_DATA", ""), name)
if os.path.isfile(cached):
    shutil.copy(cached, name)
else:
    urllib.request.urlretrieve(f"https://zenodo.org/records/17062700/files/{name}", name)
```

Plot its electron temperature and density profiles. With `lazy=True`, IMAS-Python loads data
from disk only when you use it, which keeps large datasets fast; keep your code inside the
`with` block, because the file closes when the block ends:

```{code-cell} python
with imas.DBEntry("iter_scenario_53298_seq1_DD4.nc", "r") as entry:
    cp = entry.get("core_profiles", lazy=True)
    p = cp.profiles_1d[0]
    rho = p.grid.rho_tor_norm

    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10, 4))
    ax1.plot(rho, p.electrons.temperature / 1e3)
    ax1.set_xlabel("rho_tor_norm")
    ax1.set_ylabel("T_e [keV]")
    ax2.plot(rho, p.electrons.density)
    ax2.set_xlabel("rho_tor_norm")
    ax2.set_ylabel(f"n_e [{p.electrons.density.metadata.units}]")
    fig.suptitle(f"Scenario 53298, t = {cp.time[0]:.0f} s")
    plt.show()
```

To see the plasma shape inside the first wall, use IDStools with the matching machine
description file:

```bat
curl.exe --ssl-revoke-best-effort -L -O https://zenodo.org/records/17113713/files/iter_md_wall_116000_5.nc
plotequilibrium -u iter_scenario_53298_seq1_DD4.nc --md iter_md_wall_116000_5.nc
```

(windows-conda)=
## Optional: install from conda-forge to read remote data with UDA

The pip packages cannot read data from a remote UDA server; the conda-forge build of IMAS-Core
can. Use this route only if you need remote access: it replaces Steps 1 and 2.

1. Download the Windows x86_64 Miniforge installer from
   [conda-forge.org/download](https://conda-forge.org/download/), run it, and choose
   **Just Me** (no administrator rights needed).
2. Open **Miniforge Prompt** from the Start menu and run:

```bat
conda create -n imas python=3.12 imas-python matplotlib-base "libblas=*=*openblas"
conda install -n imas --force-reinstall portablexdr
conda activate imas
pip install imas-idstools imas-simdb pyreadline3
```

Each extra option works around a packaging problem found on conda-forge for Windows in
December 2026:

- `--force-reinstall portablexdr`: two conda-forge packages install a file called `xdr.dll`,
  and the wrong one stops IMAS-Core from loading. Reinstalling `portablexdr` puts back the right
  file; netCDF keeps working.
- `libblas=*=*openblas`: with the default Intel MKL library, numpy linear algebra and matplotlib
  crash on Windows.
- `pip install ...`: IDStools and SimDB are not on conda-forge yet.

UDA cannot convert between Data Dictionary versions while reading, so open a remote data entry
in the version it was written in, then convert it:

```python
import imas

uri = "imas://<server>:<port>/uda?path=<path-on-server>;backend=hdf5"
with imas.DBEntry(uri, "r", dd_version="3.42.0") as entry:
    summary = entry.get("summary")
summary = imas.convert_ids(summary, "4.1.1")
```

If you do not know the version, open the entry without `dd_version`: the error message names
the version of the data. See {external+imas-python:doc}`multi-dd` for details.

## If something goes wrong

- **`imas` is not recognized:** the environment is not active. Run
  `%USERPROFILE%\imas-venv\Scripts\activate.bat` in Command Prompt.
- **"backend not available" or an `mdsplus` error:** the data is in MDSplus format, which
  Windows builds don't support; convert it to HDF5 first.
- **Python stops silently, or exits with code 0xC06D007F, when numpy multiplies matrices or
  matplotlib saves a figure (conda route):** your environment uses Intel MKL. Run
  `conda install -c conda-forge "libblas=*=*openblas"`, or set
  `set MKL_THREADING_LAYER=SEQUENTIAL` before starting Python.

## Going further

- The {doc}`../tutorials/index` cover IMAS-Python, IDStools and SimDB in depth; the environment
  you just made can run them locally.
- {external+imas-python:doc}`IMAS-Python documentation <intro>`, including
  {external+imas-python:doc}`lazy loading <lazy_loading>`.
- {doc}`adapting-a-code`, to make your own code read and write IMAS data.

---

*Tested on Windows 11 in December 2026 with Python 3.12, imas-python 2.3.1, imas-core 5.7.4,
imas-idstools 2.5.1 and imas-simdb 0.15.3. The Python examples are executed at every build.*
