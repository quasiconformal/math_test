# Export a complete ordinary character table from GAP/CTblLib.  The caller
# supplies MATH_GROUP, MATH_N and MATH_Q.  Output is one JSON object between
# markers so Julia can ignore any package startup messages.
if LoadPackage("ctbllib") = fail then
  Error("CTblLib is required");
fi;
if LoadPackage("io") = fail then
  Error("IO package is required to read the requested group");
fi;
SetPrintFormattingStatus("*stdout*", false);

kind := IO_getenv("MATH_GROUP");
n := Int(IO_getenv("MATH_N"));
q := Int(IO_getenv("MATH_Q"));
if n = fail or q = fail or not IsPrimePowerInt(q) or q < 2 then
  Error("invalid n or q");
fi;

source := "";
if kind = "gl" and n = 1 then
  tbl := CharacterTable("Cyclic", q-1);
  source := "CTblLib generic cyclic table";
elif kind = "gl" and n = 2 then
  tbl := CharacterTable("GL", 2, q);
  source := "CTblLib generic GL(2,q) table";
elif kind = "gl" and n = 3 and q = 5 then
  # gcd(3,5-1)=1: GL(3,5) = SL(3,5) x C4.
  tbl := CharacterTable("L3(5)") * CharacterTable("Cyclic", 4);
  source := "CTblLib L3(5) x C4";
elif kind = "sp" and n = 2 and q = 5 then
  tbl := CharacterTable("2.S4(5)");
  source := "CTblLib 2.S4(5) = Sp(4,5)";
elif kind = "g2" and n = 2 and q = 7 then
  tbl := CharacterTable("G2(7)");
  source := "CTblLib G2(7)";
else
  Print("FULL_TABLE_UNAVAILABLE\n");
  QUIT_GAP(0);
fi;
if tbl = fail then
  Error("library character table is missing");
fi;

# All labels and cyclotomic values are serialized as exact GAP expressions.
JsonQuote := function(s)
  s := ReplacedString(s, "\\", "\\\\");
  s := ReplacedString(s, "\"", "\\\"");
  s := ReplacedString(s, "\n", "\\n");
  Print("\"", s, "\"");
end;

irr := Irr(tbl);
names := ClassNames(tbl);
orders := OrdersClassRepresentatives(tbl);
centralizers := SizesCentralizers(tbl);
if kind = "gl" and n = 2 then
  classParameters := ClassParameters(tbl);
  characterParameters := CharacterParameters(tbl);
fi;
if Length(irr) <> Length(names) then
  Error("character table is not square");
fi;
Print("BEGIN_FULL_TABLE_JSON\n{");
Print("\"source\":"); JsonQuote(source);
Print(",\"order\":"); JsonQuote(String(Size(tbl)));
Print(",\"columns\":[");
for j in [1..Length(names)] do
  if j > 1 then Print(","); fi;
  Print("{");
  Print("\"name\":"); JsonQuote(names[j]);
  if kind = "gl" and n = 2 then
    Print(",\"parameter\":", String(classParameters[j]));
  fi;
  Print(",\"elementOrder\":"); JsonQuote(String(orders[j]));
  Print(",\"centralizerOrder\":"); JsonQuote(String(centralizers[j]));
  Print("}");
od;
Print("],\"rows\":[");
for i in [1..Length(irr)] do
  if i > 1 then Print(","); fi;
  Print("{");
  Print("\"name\":"); JsonQuote(Concatenation("X.", String(i)));
  if kind = "gl" and n = 2 then
    Print(",\"parameter\":", String(characterParameters[i]));
  fi;
  Print(",\"degree\":"); JsonQuote(String(irr[i][1]));
  Print(",\"values\":[");
  for j in [1..Length(names)] do
    if j > 1 then Print(","); fi;
    JsonQuote(String(irr[i][j]));
  od;
  Print("]}");
od;
Print("]}\nEND_FULL_TABLE_JSON\n");
QUIT_GAP(0);
