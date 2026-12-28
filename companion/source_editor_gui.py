"""Tk desktop manual source editor. Run locally with Python 3.11+ and Tk."""
from __future__ import annotations
from pathlib import Path
from queue import Queue, Empty
from threading import Thread
import tkinter as tk
from tkinter import ttk, filedialog, messagebox

from source_editor import open_document, edit_document, resolve_file, MAX_IMAGE
from resources import sha256_file


class SourceEditor(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("RevAPK · Editor source lokal")
        self.geometry("1100x750")
        self.minsize(720,500)
        self.project=tk.StringVar();self.relative=tk.StringVar()
        self.query=tk.StringVar();self.replacement=tk.StringVar()
        self.status=tk.StringVar(value="Pilih proyek decoded dan file.")
        self.document=None;self.image_bytes=None;self.busy=False
        self.events=Queue();self.buttons=[]
        frame=ttk.Frame(self,padding=12);frame.pack(fill="both",expand=True)
        ttk.Label(frame,text="Editor Smali dan UI resource",font=("TkDefaultFont",18,"bold")).pack(anchor="w")
        ttk.Label(frame,text="Penyimpanan selalu menghasilkan proyek varian baru. Tidak ada patch otomatis.").pack(anchor="w",pady=(2,10))
        self.row(frame,"Proyek",self.project,self.choose_project)
        self.row(frame,"File relatif",self.relative,self.choose_file)
        actions=ttk.Frame(frame);actions.pack(fill="x",pady=8)
        for label,fn in (("Buka",self.load),("Ganti gambar PNG…",self.choose_png),
                         ("Preview diff",self.preview),("Simpan varian…",self.save)):
            b=ttk.Button(actions,text=label,command=fn);b.pack(side="left",padx=(0,6));self.buttons.append(b)
        self.findbar=ttk.Frame(frame);self.findbar.pack(fill="x")
        ttk.Label(self.findbar,text="Cari").pack(side="left")
        ttk.Entry(self.findbar,textvariable=self.query,width=25).pack(side="left",padx=4)
        ttk.Button(self.findbar,text="Berikutnya",command=self.find).pack(side="left")
        ttk.Label(self.findbar,text="Ganti pilihan").pack(side="left",padx=(12,4))
        ttk.Entry(self.findbar,textvariable=self.replacement,width=25).pack(side="left")
        ttk.Button(self.findbar,text="Ganti",command=self.replace_selection).pack(side="left",padx=4)
        panes=ttk.Panedwindow(frame,orient="horizontal");panes.pack(fill="both",expand=True,pady=8)
        self.editor=self.textpane(panes,"Source (UTF-8)",False)
        self.diff=self.textpane(panes,"Preview / hasil",True)
        ttk.Label(frame,textvariable=self.status).pack(anchor="w")
        self.after(100,self.poll)

    def row(self,parent,title,var,pick):
        frame=ttk.Frame(parent);frame.pack(fill="x",pady=3)
        ttk.Label(frame,text=title,width=14).pack(side="left")
        ttk.Entry(frame,textvariable=var).pack(side="left",fill="x",expand=True)
        ttk.Button(frame,text="Pilih…",command=pick).pack(side="left",padx=5)

    def textpane(self,panes,title,readonly):
        frame=ttk.Frame(panes);panes.add(frame,weight=1)
        ttk.Label(frame,text=title).pack(anchor="w")
        body=ttk.Frame(frame);body.pack(fill="both",expand=True)
        text=tk.Text(body,wrap="none",undo=not readonly,font=("TkFixedFont",10))
        x=ttk.Scrollbar(body,orient="horizontal",command=text.xview)
        y=ttk.Scrollbar(body,command=text.yview)
        x.pack(side="bottom",fill="x");y.pack(side="right",fill="y");text.pack(fill="both",expand=True)
        text.configure(xscrollcommand=x.set,yscrollcommand=y.set)
        if readonly:text.configure(state="disabled")
        return text

    def choose_project(self):
        value=filedialog.askdirectory()
        if value:self.project.set(value);self.relative.set("")
    def choose_file(self):
        root=Path(self.project.get())/"decoded"
        value=filedialog.askopenfilename(initialdir=root)
        if value:
            try:self.relative.set(Path(value).resolve().relative_to(root.resolve()).as_posix())
            except ValueError:messagebox.showerror("RevAPK","Pilih file dalam decoded/.")

    def paths(self):
        if not self.project.get().strip() or not self.relative.get().strip():
            raise ValueError("Pilih proyek dan file.")
        return Path(self.project.get()).resolve(),self.relative.get().strip()

    def run(self,work,callback):
        if self.busy:return
        self.busy=True;self.status.set("Memproses…")
        for button in self.buttons:button.configure(state="disabled")
        def worker():
            try:self.events.put((callback,work(),None))
            except Exception as error:self.events.put((callback,None,error))
        Thread(target=worker,daemon=True).start()
    def poll(self):
        try:callback,result,error=self.events.get_nowait()
        except Empty:pass
        else:
            self.busy=False
            for button in self.buttons:button.configure(state="normal")
            if error:
                self.status.set("Gagal");messagebox.showerror("RevAPK",str(error))
            else:callback(result)
        self.after(100,self.poll)

    def load(self):
        try:root,relative=self.paths()
        except ValueError as e:messagebox.showerror("RevAPK",str(e));return
        def work():
            _,path,kind=resolve_file(root,relative)
            if kind=="png":return {"kind":"png","sha256":sha256_file(path),"text":""}
            return open_document(root,relative)
        def loaded(doc):
            self.document=(root,relative,doc);self.image_bytes=None
            self.editor.configure(state="normal");self.editor.delete("1.0","end")
            self.editor.insert("1.0",doc["text"]);self.editor.edit_reset()
            if doc["kind"]=="png":self.editor.configure(state="disabled")
            self.show_diff("")
            self.status.set(f"Terbuka: {relative} | SHA-256 {doc['sha256'][:12]}…")
        self.run(work,loaded)
    def choose_png(self):
        if self.document is None or self.document[2]["kind"]!="png":
            messagebox.showinfo("RevAPK","Buka resource PNG terlebih dahulu.");return
        file=filedialog.askopenfilename(filetypes=[("PNG","*.png")])
        if not file:return
        path=Path(file)
        if path.stat().st_size>MAX_IMAGE:
            messagebox.showerror("RevAPK","PNG terlalu besar.");return
        self.image_bytes=path.read_bytes();self.status.set("PNG pengganti dipilih. Preview sebelum menyimpan.")
    def current(self):
        if self.document is None:raise ValueError("Buka file terlebih dahulu.")
        root,relative,doc=self.document
        if self.paths()!=(root,relative):raise ValueError("Proyek/path berubah. Buka ulang.")
        if doc["kind"]=="png":
            if self.image_bytes is None:raise ValueError("Pilih PNG pengganti.")
            data=self.image_bytes
        else:data=self.editor.get("1.0","end-1c").encode("utf-8")
        return root,relative,doc["sha256"],data
    def show_diff(self,value):
        self.diff.configure(state="normal");self.diff.delete("1.0","end")
        self.diff.insert("1.0",value);self.diff.configure(state="disabled")
    def preview(self):
        try:args=self.current()
        except ValueError as e:messagebox.showerror("RevAPK",str(e));return
        self.run(lambda:edit_document(*args),lambda report:(
            self.show_diff(report.get("diff",str(report))),self.status.set("Preview siap. Belum menyimpan.")))
    def save(self):
        try:args=self.current()
        except ValueError as e:messagebox.showerror("RevAPK",str(e));return
        parent=filedialog.askdirectory(title="Folder induk varian baru")
        if not parent:return
        dest=Path(parent)/("revapk-variant-"+args[2][:8])
        if not messagebox.askyesno("Buat varian?",f"Simpan ke {dest}?\nProyek asli tidak diubah."):
            return
        self.run(lambda:edit_document(*args,dest),lambda result:(
            self.show_diff(result.get("diff",str(result))),self.status.set("Varian dibuat: "+result["project"])))
    def find(self):
        q=self.query.get()
        if not q:return
        result=self.editor.search(q,"insert +1c",stopindex="end",nocase=True)
        if not result:result=self.editor.search(q,"1.0",stopindex="end",nocase=True)
        if result:
            self.editor.tag_remove("sel","1.0","end");self.editor.tag_add("sel",result,f"{result}+{len(q)}c")
            self.editor.mark_set("insert",result);self.editor.see(result)
    def replace_selection(self):
        if self.editor.cget("state")!="normal":return
        try:start,end=self.editor.index("sel.first"),self.editor.index("sel.last")
        except tk.TclError:return
        self.editor.delete(start,end);self.editor.insert(start,self.replacement.get())


if __name__=="__main__":SourceEditor().mainloop()
