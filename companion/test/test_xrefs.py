import sys
from pathlib import Path
import unittest
sys.path.insert(0,str(Path(__file__).parents[1]))
import xrefs


class XrefsTest(unittest.TestCase):
    def setUp(self):
        self.method = lambda n: "Ltest/A;->"+n+"()V"
        a,b,c,external=map(self.method,("a","b","c","ext"))
        self.report={"methods":[{"id":name,"source":"A.smali","line":i+1} for i,name in enumerate((a,b,c))],
                     "invokeSites":[{"from":src,"to":dst,"line":i+20} for i,(src,dst) in enumerate(((a,b),(b,c),(c,a),(c,external)))],
                     "partial":False,"warnings":[]}
    def test_bidirectional_cycle_and_external(self):
        result=xrefs.explore(self.report,self.method("b"),3)
        self.assertEqual(len(result["nodes"]),4)
        self.assertEqual(len(result["sites"]),4)
        external=next(n for n in result["nodes"] if n["id"]==self.method("ext"))
        self.assertEqual(external["kind"],"external")
        self.assertIn("digraph xrefs",xrefs.dot(result))
    def test_direction_and_depth(self):
        result=xrefs.explore(self.report,self.method("b"),1,"incoming")
        self.assertEqual({n["id"] for n in result["nodes"]},{self.method("a"),self.method("b")})
        result=xrefs.explore(self.report,self.method("b"),1,"outgoing")
        self.assertEqual({n["id"] for n in result["nodes"]},{self.method("b"),self.method("c")})
    def test_reject_invalid_and_duplicate_root(self):
        for depth in (0,9,True):
            with self.assertRaises(ValueError):xrefs.explore(self.report,self.method("a"),depth)
        self.report["methods"].append(self.report["methods"][0])
        with self.assertRaises(ValueError):xrefs.explore(self.report,self.method("a"))
