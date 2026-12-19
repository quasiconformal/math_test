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

# GL(2,q): derive each cell independently using the two Deligne--Lusztig
# characters.  On scalar and Jordan classes their Green functions are
# (q+1,1) for the split torus and (-(q-1),1) for the nonsplit torus.
DeriveGL2 := function(cp, gp)
  local family, cl, a, b, k, l, m, z, split, nonsplit, value;
  family := cp[1]; cl := gp[1];
  split := 0; nonsplit := 0;
  if family = 1 or family = 2 then
    k := cp[2];
    if cl = 1 then
      m := gp[2]; z := E(q-1)^(2*k*m);
      split := (q+1)*z; nonsplit := -(q-1)*z;
    elif cl = 2 then
      m := gp[2]; z := E(q-1)^(2*k*m);
      split := z; nonsplit := z;
    elif cl = 3 then
      a := gp[2][1]; b := gp[2][2];
      split := 2*E(q-1)^(k*(a+b));
    else
      m := gp[2]; nonsplit := 2*E(q-1)^(k*m);
    fi;
    if family = 1 then value := (split+nonsplit)/2;
    else value := (split-nonsplit)/2; fi;
  elif family = 3 then
    k := cp[2][1]; l := cp[2][2];
    if cl = 1 then
      split := (q+1)*E(q-1)^((k+l)*gp[2]);
    elif cl = 2 then
      split := E(q-1)^((k+l)*gp[2]);
    elif cl = 3 then
      a := gp[2][1]; b := gp[2][2];
      split := E(q-1)^(k*a+l*b)+E(q-1)^(k*b+l*a);
    fi;
    value := split;
  else
    l := cp[2];
    if cl = 1 then
      nonsplit := -(q-1)*E(q-1)^(l*gp[2]);
    elif cl = 2 then
      nonsplit := E(q-1)^(l*gp[2]);
    elif cl = 4 then
      m := gp[2];
      nonsplit := E(q^2-1)^(l*m)+E(q^2-1)^(l*q*m);
    fi;
    value := -nonsplit;
  fi;
  return rec(value:=value, split:=split, nonsplit:=nonsplit);
end;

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
    if kind = "gl" and n = 2 then
      trace := DeriveGL2(characterParameters[i], classParameters[j]);
      if trace.value <> irr[i][j] then
        Error("Green / Deligne--Lusztig derivation disagrees with CTblLib");
      fi;
      JsonQuote(String(trace.value));
    else
      JsonQuote(String(irr[i][j]));
    fi;
  od;
  Print("]");
  if kind = "gl" and n = 2 then
    Print(",\"traces\":[");
    for j in [1..Length(names)] do
      if j > 1 then Print(","); fi;
      trace := DeriveGL2(characterParameters[i], classParameters[j]);
      Print("[\""); Print(String(trace.split)); Print("\",\"");
      Print(String(trace.nonsplit)); Print("\"]");
    od;
    Print("]");
  fi;
  Print("}");
od;
Print("]}\nEND_FULL_TABLE_JSON\n");
QUIT_GAP(0);
