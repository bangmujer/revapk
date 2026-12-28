import sys
from pathlib import Path
import unittest

sys.path.insert(0,str(Path(__file__).parents[1]))
from cfg import graph_from_text,dot


class CFGTest(unittest.TestCase):
    def test_if_goto_and_back_edge(self):
        text=""".class public Lexample/Test;
.super Ljava/lang/Object;
.method public static count(I)I
    .locals 1
    const/4 v0, 0x0
    :loop
    if-ge v0, p0, :done
    add-int/lit8 v0, v0, 0x1
    goto :loop
    :done
    return v0
.end method
"""
        graph=graph_from_text(text,"test.smali","Lexample/Test;->count(I)I")
        self.assertFalse(graph["partial"])
        self.assertEqual(len(graph["blocks"]),4)
        self.assertIn({"from":"B2","to":"B1","kind":"goto"},graph["edges"])
        self.assertIn({"from":"B1","to":"B3","kind":"condition-true"},graph["edges"])
        self.assertNotIn("const/4 v0",dot(graph))
    def test_switch_and_conservative_catch(self):
        text=""".class public Lexample/Test;
.super Ljava/lang/Object;
.method public static select(I)V
    .locals 1
    :try_start
    packed-switch p0, :switch_data
    return-void
    :case_a
    return-void
    :try_end
    :handler
    move-exception v0
    return-void
    .catch Ljava/lang/Exception; {:try_start .. :try_end} :handler
    :switch_data
    .packed-switch 0x0
        :case_a
    .end packed-switch
.end method
"""
        graph=graph_from_text(text,"test.smali","Lexample/Test;->select(I)V")
        self.assertFalse(graph["partial"])
        kinds={edge["kind"] for edge in graph["edges"]}
        self.assertTrue({"switch-case","switch-default","exception-possible"}.issubset(kinds))
        self.assertEqual(sum(b["instructionCount"] for b in graph["blocks"]),5)
    def test_unresolved_label_is_not_invented(self):
        text=".class public Lexample/Test;\n.method public static run()V\n.locals 0\ngoto :missing\n.end method\n"
        result=graph_from_text(text,"test.smali","Lexample/Test;->run()V")
        self.assertTrue(result["partial"])
        self.assertEqual(result["edges"],[])
