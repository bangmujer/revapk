"""Optional desktop GUI for safe decoded-project variants and static review.

Requires Python with Tk. This UI operates on local projects created using
revapk.mjs decode. No app execution, signing keys, or network access.
"""
from __future__ import annotations
import json
from pathlib import Path
from queue import Queue, Empty
import threading
import tkinter as tk
from tkinter import filedialog, messagebox, ttk

from project_tools import edit_sdk, structure, project_diff, SDK_KEYS
from resources import create_variant, MAX_XML
from variants import inspect as inspect_variant, create as create_safe_variant
from xrefs import explore
from translations import template as translation_template, apply as apply_translations, MAX_TEMPLATE
from intents import inventory as intent_inventory


class Editor(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("RevAPK — Editor proyek lokal")
        self.geometry("920x680")
        self.minsize(640, 480)
        self.project = tk.StringVar()
        self.output = tk.StringVar()
        self.profile = tk.StringVar()
        self.mapping = tk.StringVar()
        self.compare = tk.StringVar()
        self.sdk = {key: tk.StringVar() for key in SDK_KEYS}
        self.variant_fields = {key: tk.StringVar() for key in ("label", "package", "locales", "densities", "abis")}
        self.xref_method = tk.StringVar()
        self.xref_depth = tk.StringVar(value="3")
        self.xref_direction = tk.StringVar(value="both")
        self.translation_locale = tk.StringVar(value="values-id")
        self.translation_file = tk.StringVar()
        self.events = Queue()
        self.busy = False
        self.actions = []
        container = ttk.Frame(self, padding=16)
        container.pack(fill="both", expand=True)
        ttk.Label(container, text="RevAPK · Editor project", font=("TkDefaultFont", 18, "bold")).pack(anchor="w")
        ttk.Label(container, text="Proyek decoded milik sendiri. Edit membuat varian baru; hasil harus direbuild dan diuji.").pack(anchor="w", pady=(4, 12))
        self.path_row(container, "Proyek", self.project, self.select_project)
        self.path_row(container, "Output varian baru", self.output, self.select_output)
        tabs = ttk.Notebook(container)
        tabs.pack(fill="x", pady=12)
        sdk_tab, profile_tab, structure_tab, diff_tab, variant_tab, translation_tab = [ttk.Frame(tabs, padding=10) for _ in range(6)]
        for pane, label in zip((sdk_tab, profile_tab, structure_tab, diff_tab, variant_tab, translation_tab),
                               ("SDK / Manifest", "Resource", "Struktur Smali", "Diff proyek", "Varian APK", "Terjemahan")):
            tabs.add(pane, text=label)
        row = ttk.Frame(sdk_tab)
        row.pack(fill="x")
        for title, key in zip(("Min API", "Target API", "Max API"), SDK_KEYS):
            ttk.Label(row, text=title).pack(side="left", padx=(0, 4))
            ttk.Entry(row, width=8, textvariable=self.sdk[key]).pack(side="left", padx=(0, 16))
        ttk.Label(sdk_tab, text="Kosong = pertahankan nilai. targetSdk tidak dapat diturunkan.").pack(anchor="w", pady=5)
        self.button(sdk_tab, "Preview perubahan SDK", lambda: self.sdk_action(False))
        self.button(sdk_tab, "Buat varian SDK", lambda: self.sdk_action(True))
        self.button(sdk_tab, "Intent filters", self.intent_action)
        self.path_row(profile_tab, "Profil JSON", self.profile,
                      lambda: self.pick_file(self.profile, [("JSON", "*.json")]))
        self.button(profile_tab, "Preview resource", lambda: self.resource_action(False))
        self.button(profile_tab, "Buat varian resource", lambda: self.resource_action(True))
        self.path_row(structure_tab, "Mapping R8 opsional", self.mapping,
                      lambda: self.pick_file(self.mapping, [("Text", "*.txt")]))
        xref = ttk.Frame(structure_tab)
        xref.pack(fill="x", pady=4)
        ttk.Label(xref, text="ID method").pack(side="left")
        ttk.Entry(xref, textvariable=self.xref_method).pack(side="left", fill="x", expand=True, padx=5)
        ttk.Combobox(xref, textvariable=self.xref_direction, values=("both", "incoming", "outgoing"), state="readonly", width=10).pack(side="left")
        ttk.Spinbox(xref, from_=1, to=8, textvariable=self.xref_depth, width=4).pack(side="left", padx=5)
        self.button(structure_tab, "Petakan deklarasi, invoke & branch", self.graph_action)
        self.button(structure_tab, "Telusuri XREF", self.xref_action)
        self.path_row(diff_tab, "Proyek pembanding", self.compare,
                      lambda: self.pick_directory(self.compare))
        self.button(diff_tab, "Bandingkan hash file", self.diff_action)
        for key, label in (("label", "Label aplikasi"), ("package", "Application ID baru"),
                           ("locales", "Hapus locale (CSV)"), ("densities", "Hapus density (CSV)"),
                           ("abis", "Pertahankan ABI (CSV)")):
            field = ttk.Frame(variant_tab)
            field.pack(fill="x", pady=2)
            ttk.Label(field, text=label, width=24).pack(side="left")
            ttk.Entry(field, textvariable=self.variant_fields[key]).pack(side="left", fill="x", expand=True)
        ttk.Label(variant_tab, text="Application ID: manifest sederhana saja, bukan refactor kode.").pack(anchor="w")
        self.button(variant_tab, "Inventaris", self.variant_inspect)
        self.button(variant_tab, "Preview varian", lambda: self.variant_action(False))
        self.button(variant_tab, "Buat varian", lambda: self.variant_action(True))
        locale_row = ttk.Frame(translation_tab)
        locale_row.pack(fill="x", pady=4)
        ttk.Label(locale_row, text="Locale baru").pack(side="left")
        ttk.Entry(locale_row, textvariable=self.translation_locale).pack(side="left", padx=5)
        self.path_row(translation_tab, "Dokumen terjemahan", self.translation_file,
                      lambda: self.pick_file(self.translation_file, [("JSON", "*.json")]))
        ttk.Label(translation_tab, text="Ekspor template, isi translation, lalu preview dan buat varian.").pack(anchor="w")
        self.button(translation_tab, "Buat template", self.translation_export)
        self.button(translation_tab, "Preview", lambda: self.translation_apply(False))
        self.button(translation_tab, "Buat varian", lambda: self.translation_apply(True))
        self.status = tk.StringVar(value="Siap")
        ttk.Label(container, textvariable=self.status).pack(anchor="w")
        result_frame = ttk.Frame(container)
        result_frame.pack(fill="both", expand=True)
        self.result = tk.Text(result_frame, wrap="none", height=16, state="disabled")
        y = ttk.Scrollbar(result_frame, command=self.result.yview)
        x = ttk.Scrollbar(result_frame, orient="horizontal", command=self.result.xview)
        self.result.configure(yscrollcommand=y.set, xscrollcommand=x.set)
        y.pack(side="right", fill="y"); x.pack(side="bottom", fill="x")
        self.result.pack(fill="both", expand=True)
        self.after(100, self.poll)

    def path_row(self, parent, title, variable, pick):
        row = ttk.Frame(parent)
        row.pack(fill="x", pady=3)
        ttk.Label(row, text=title, width=22).pack(side="left")
        ttk.Entry(row, textvariable=variable).pack(side="left", fill="x", expand=True)
        ttk.Button(row, text="Pilih…", command=pick).pack(side="left", padx=(6, 0))

    def button(self, parent, text, callback):
        button = ttk.Button(parent, text=text, command=lambda: self.guard(callback))
        button.pack(side="left", pady=5, padx=(0, 6))
        self.actions.append(button)

    def guard(self, callback):
        try:
            callback()
        except (ValueError, OSError) as e:
            messagebox.showerror("RevAPK", str(e))

    def pick_directory(self, variable):
        path = filedialog.askdirectory()
        if path:
            variable.set(path)

    def select_project(self):
        self.pick_directory(self.project)

    def select_output(self):
        parent = filedialog.askdirectory(title="Pilih folder induk untuk proyek baru")
        if parent:
            self.output.set(str(Path(parent) / "revapk-variant"))

    def pick_file(self, variable, filetypes):
        selected = filedialog.askopenfilename(filetypes=filetypes)
        if selected:
            variable.set(selected)

    def path(self, value, label):
        if not value.strip():
            raise ValueError(f"{label} wajib diisi")
        return Path(value)

    def destination(self, apply):
        if not apply:
            return None
        output = self.path(self.output.get(), "Output")
        if output.exists():
            raise ValueError("Output harus belum ada")
        if not messagebox.askyesno("Buat varian?", f"Buat proyek baru di:\n{output}\n\nProyek asli tetap utuh."):
            raise ValueError("Dibatalkan")
        return output

    def sdk_action(self, apply):
        source = self.path(self.project.get(), "Proyek")
        values = {key: var.get().strip() for key, var in self.sdk.items() if var.get().strip()}
        target = self.destination(apply)
        self.run(lambda: edit_sdk(source, values, target))

    def resource_action(self, apply):
        source = self.path(self.project.get(), "Proyek")
        profile = self.path(self.profile.get(), "Profil")
        target = self.destination(apply)
        def work():
            if profile.stat().st_size > MAX_XML:
                raise ValueError("Profil terlalu besar")
            return create_variant(source, json.loads(profile.read_text()), target)
        self.run(work)

    def graph_action(self):
        source = self.path(self.project.get(), "Proyek")
        mapping = Path(self.mapping.get()) if self.mapping.get().strip() else None
        self.run(lambda: structure(source, mapping))

    def intent_action(self):
        source = self.path(self.project.get(), "Proyek")
        self.run(lambda: intent_inventory(source))

    def translation_export(self):
        source = self.path(self.project.get(), "Proyek")
        locale = self.translation_locale.get().strip()
        output = filedialog.asksaveasfilename(defaultextension=".json", filetypes=[("JSON", "*.json")])
        if not output:
            return
        destination = Path(output)
        def work():
            result = translation_template(source, locale)
            with destination.open("x", encoding="utf-8") as stream:
                json.dump(result, stream, indent=2, ensure_ascii=False)
            return {"template": str(destination), "strings": len(result["strings"]), "skipped": result["skipped"]}
        self.run(work)

    def translation_apply(self, apply):
        source = self.path(self.project.get(), "Proyek")
        document = self.path(self.translation_file.get(), "Dokumen")
        output = self.destination(apply)
        def work():
            if document.stat().st_size > MAX_TEMPLATE:
                raise ValueError("Dokumen terjemahan terlalu besar")
            return apply_translations(source, json.loads(document.read_text(encoding="utf-8")), output)
        self.run(work)

    def xref_action(self):
        source = self.path(self.project.get(), "Proyek")
        mapping = Path(self.mapping.get()) if self.mapping.get().strip() else None
        method = self.xref_method.get().strip()
        depth = int(self.xref_depth.get())
        direction = self.xref_direction.get()
        self.run(lambda: explore(structure(source, mapping), method, depth, direction))

    def variant_inspect(self):
        source = self.path(self.project.get(), "Proyek")
        self.run(lambda: inspect_variant(source))

    def variant_action(self, apply):
        source = self.path(self.project.get(), "Proyek")
        values = {key: var.get().strip() for key, var in self.variant_fields.items()}
        def csv(key):
            return [part.strip() for part in values[key].split(",") if part.strip()]
        options = dict(label=values["label"] or None, package=values["package"] or None,
                       remove_locales=csv("locales"), remove_densities=csv("densities"),
                       keep_abis=csv("abis"))
        target = self.destination(apply)
        self.run(lambda: create_safe_variant(source, target, **options))

    def diff_action(self):
        source = self.path(self.project.get(), "Proyek")
        other = self.path(self.compare.get(), "Proyek pembanding")
        self.run(lambda: project_diff(source, other))

    def run(self, work):
        if self.busy:
            return
        self.busy = True
        self.status.set("Sedang memproses…")
        for button in self.actions:
            button.configure(state="disabled")
        def worker():
            try:
                output = json.dumps(work(), indent=2, ensure_ascii=False)
                # Bound GUI rendering independently of the CLI output.
                self.events.put((True, output[:1_000_000] + ("\n[Tampilan dipotong; gunakan CLI untuk hasil lengkap.]" if len(output)>1_000_000 else "")))
            except Exception as error:
                self.events.put((False, str(error)))
        threading.Thread(target=worker, daemon=True).start()

    def poll(self):
        try:
            ok, output = self.events.get_nowait()
        except Empty:
            pass
        else:
            self.result.configure(state="normal")
            self.result.delete("1.0", "end")
            self.result.insert("1.0", output)
            self.result.configure(state="disabled")
            self.status.set("Selesai" if ok else "Gagal")
            for button in self.actions:
                button.configure(state="normal")
            self.busy = False
        self.after(100, self.poll)


if __name__ == "__main__":
    Editor().mainloop()
