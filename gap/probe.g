if LoadPackage("ctbllib") = fail then
  Error("CTblLib is unavailable");
fi;

for name in ["L3(5)", "2.S4(5)", "G2(7)"] do
  t := CharacterTable(name);
  if t = fail then
    Print(name, ": unavailable\n");
  else
    Print(name, ": size=", Size(t), ", characters=", Length(Irr(t)),
          ", classes=", NrConjugacyClasses(t), "\n");
  fi;
od;

gl := CharacterTable("L3(5)") * CharacterTable(CyclicGroup(4));
Print("GL3(5) via L3(5)xC4: size=", Size(gl),
      ", characters=", Length(Irr(gl)),
      ", classes=", NrConjugacyClasses(gl), "\n");
QUIT_GAP(0);
