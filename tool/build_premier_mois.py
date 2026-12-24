import json, re, sys
NB='\u00a0'
def nbsp(x):
    if isinstance(x,str):
        x=re.sub(r' ([?!:;»])', NB+r'\1', x); x=re.sub(r'« ', '«'+NB, x); return x
    if isinstance(x,list): return [nbsp(i) for i in x]
    if isinstance(x,dict): return {k:(nbsp(v) if k not in('id','type','level','trigger') else v) for k,v in x.items()}
    return x

L1q = """Qu'est-ce qui t'a fait sourire cette semaine ?
Ta chanson honteuse préférée, celle que tu chantes à fond seul en voiture ?
Le plat que tu pourrais manger tous les jours sans te lasser ?
Un talent caché que peu de gens connaissent ?
Le dernier film ou la dernière série qui t'a vraiment marqué ?
Ton dimanche idéal, du réveil au coucher ?
Un souvenir d'enfance qui te fait encore rire ?
Le surnom qu'on te donnait petit, et pourquoi ?
Quelle est la chose la plus spontanée que tu aies faite ?
Un endroit où tu te sens vraiment bien ?
Qu'est-ce que tes amis disent de toi quand tu n'es pas là ?
Ta plus grosse peur un peu ridicule ?
Le métier que tu voulais faire à 10 ans ?
Si tu gagnais une journée entièrement libre demain, tu ferais quoi ?
Quelle petite chose peut te mettre de bonne humeur pour toute la journée ?
Un voyage qui t'a changé, même un peu ?
Qu'est-ce que tu as pensé de moi la première fois ? (On a le droit d'être honnête.)
Ton premier souvenir de vacances ?
Tu as une passion dont tu pourrais parler pendant des heures ?
Qu'est-ce qui te donne envie de revoir quelqu'un après un premier rendez-vous ?""".split('\n')
CC = [l.split(' | ') for l in """Mer | Montagne
Chien | Chat
Lève-tôt | Couche-tard
Sucré | Salé
Ville | Campagne
Film | Série
Été | Hiver
Texto | Appel
Soirée à la maison | Sortie entre amis
Organisé | Improvisé
Thé | Café
Livre | Podcast
Road trip | Hôtel tout compris
Cuisiner | Commander
Toujours à l'heure | Toujours 5 minutes en retard
Musique douce | Musique à fond
Plage | Musée
Rire aux éclats | Sourire en coin
Surprise | Tout prévoir
Coucher de soleil | Lever de soleil""".split('\n')]
DV1 = """Au petit-déjeuner, tu es plutôt sucré ou salé ?
Pour te préparer avant de sortir, il te faut moins de 15 minutes, 30 minutes, ou plus d'une heure ?
En vacances, tu préfères un programme chargé ou rien de prévu ?
Le genre de film que tu choisis en premier : comédie, action, romance ou horreur ?
Quand il y a un problème, tu en parles tout de suite, ou tu attends un peu ?
Tu as plutôt beaucoup d'amis, ou quelques amis très proches ?""".split('\n')
L2q = """Trois mots que tes proches utiliseraient pour te décrire ?
Quand tu es fatigué ou stressé, ça se voit comment ?
Qu'est-ce qui t'agace tout de suite chez quelqu'un ?
Tu es plutôt du genre à dire les choses franchement, ou à prendre des gants ?
Comment tu réagis quand on te fait une critique ?
Une qualité dont tu es fier ?
Un défaut que tu assumes ?
Qu'est-ce qui te fait te sentir vraiment écouté ?
À quoi ressemble une semaine normale pour toi ?
Le téléphone pendant un repas à deux : pas de souci, ou ça dérange ?
Tu as besoin de combien de moments seul par semaine pour être bien ?
Le sport, la cuisine, le ménage : qu'est-ce qui fait partie de ton quotidien ?
Quand on se voit peu, comment tu aimes avoir des nouvelles : messages toute la journée, un appel le soir, ou juste de temps en temps ?
Les réseaux sociaux, ça prend quelle place dans ta vie ?
Qui sont les personnes les plus importantes pour toi aujourd'hui ?
Comment se passent les repas de famille chez toi ?
Ton meilleur ami, tu le connais depuis quand ? Qu'est-ce qui fait que ça dure ?
Qu'est-ce que ta dernière relation t'a appris sur toi ? (Pas besoin de détails, et le joker est permis.)
À quel moment tu as l'impression de vraiment faire confiance à quelqu'un ?
Quelle est la chose qu'on doit savoir sur toi pour bien te comprendre ?
Qu'est-ce qui te fait te sentir aimé : les mots, les gestes, les cadeaux, le temps passé ensemble ou les attentions ?
Comment tu montres à quelqu'un qu'il compte pour toi ?
Qu'est-ce qui t'a donné envie de continuer à me parler ?
Qu'est-ce que tu aimerais qu'on découvre ensemble ces prochaines semaines ?""".split('\n')
DV2 = """Quand tu es contrarié, tu préfères en parler tout de suite, ou prendre du recul ?
Ce qui te fait le plus te sentir aimé : les mots, les gestes, les cadeaux, le temps ou les attentions ?
Ta plus grande qualité, selon toi ?
Tu es plutôt économe ou dépensier ?
Ton premier réflexe le matin : téléphone, café, douche ou encore 5 minutes au lit ?
Si tu partais vivre loin, ce qui te manquerait le plus : ta famille, tes amis, ta ville ou ton travail ?""".split('\n')
L3q = """Quelles sont les trois valeurs sans lesquelles tu ne pourrais pas vivre ?
Le mensonge : y a-t-il des petits mensonges acceptables pour toi ?
Qu'est-ce qui te rend fier dans la façon dont tu as été élevé ?
Pour toi, être fidèle, ça commence où et ça s'arrête où ?
Quelle cause ou quel sujet te tient vraiment à cœur ?
Qu'est-ce que le respect, concrètement, dans un couple ?
Dans un couple, tu as besoin de beaucoup de temps ensemble ou d'espace pour chacun ?
La jalousie : un peu, c'est mignon, ou jamais ?
Une dispute, pour toi, ça se règle comment ?
Vivre ensemble : tu l'imagines plutôt vite, ou après longtemps ?
Les tâches de la maison : comment tu imagines le partage ?
Quel couple autour de toi t'inspire, et pourquoi ?
Qu'est-ce qui pourrait te faire partir d'une relation ?
Une amitié très proche avec quelqu'un qui pourrait plaire, quand on est en couple : aucun problème, ou ça dépend ?
Tu es plutôt économe ou dépensier ? Donne un exemple.
Au restaurant au début d'une relation : chacun paie, on alterne, ou l'un des deux paie ?
Plus tard en couple : compte commun, comptes séparés, ou un peu des deux ?
Quelle place le travail prend dans ta vie, et quelle place tu voudrais qu'il prenne ?
Ton grand projet pour les cinq prochaines années ?
Tu as envie d'avoir des enfants un jour ? Sans pression, juste pour savoir.
Si oui : plutôt bientôt, dans quelques années, ou tu ne sais pas encore ?
Qu'est-ce que tu voudrais transmettre à tes enfants, si tu en as ?
La belle-famille : proche et présente, ou chacun chez soi ?
Où te vois-tu vivre plus tard : ici, ailleurs en France, à l'étranger ?
Qu'est-ce qui t'a surpris chez moi depuis qu'on se connaît ?
Qu'est-ce que tu aimerais qu'on fasse ensemble dans les prochains mois ?
Il y a un sujet dont tu as peur de parler avec moi ? (Le joker est permis.)
Avec tout ce qu'on s'est dit ce mois-ci, qu'est-ce que tu retiens de nous ?""".split('\n')
FOI = """Qu'est-ce que la foi, ou la spiritualité, t'apporte au quotidien ?
Quelle place la prière, la méditation ou la pratique a-t-elle dans ta journée ou ta semaine ?
Ta foi a-t-elle changé au fil de ta vie ? Comment ?
Y a-t-il un moment où ta foi, ou tes convictions, t'ont vraiment aidé ?
Est-ce important pour toi que la personne avec qui tu construis partage ta foi ? Pourquoi ?
Ce que tu manges ou ne manges pas, c'est important pour toi au quotidien ?
Les fêtes religieuses ou traditionnelles : tu les vis comment, et avec qui ?
Le jour de repos, le jeûne, les temps de prière : y a-t-il des moments que je dois connaître pour bien m'organiser avec toi ?
L'alcool, les sorties, la tenue : y a-t-il des choses importantes pour toi à savoir dès maintenant ?
Pour toi, apprendre à se connaître, c'est en vue du mariage, ou on verra ?
À quel moment aimerais-tu me présenter à ta famille ?
L'avis de ta famille sur la personne que tu choisis : il compte jusqu'où ?
Y a-t-il des étapes ou des limites importantes pour toi avant le mariage ? (Le joker est permis.)
Un couple de deux religions, ou un croyant et un non-croyant : c'est possible pour toi ? À quelles conditions ?
Le mariage : religieux, civil, les deux, ou pas de mariage ?
Dans quelle foi, ou sans foi, aimerais-tu élever tes enfants ?
Si vos enfants choisissaient plus tard une autre voie que la tienne, comment le vivrais-tu ?
Qu'est-ce que tu aimerais transmettre de ta foi ou de tes valeurs, quoi qu'il arrive ?""".split('\n')
INT = """Les câlins, les mains qui se tiennent, les gestes tendres : tu en as besoin de beaucoup ?
La tendresse en public : ça te plaît, ou tu préfères la discrétion ?
Qu'est-ce qui te fait te sentir désiré, sans que ce soit physique ?
Un geste tout simple qui te touche particulièrement ?
Pour toi, l'intimité vient plutôt vite, ou avec le temps et la confiance ?
Qu'est-ce qui te met en confiance avec quelqu'un ?
Dire « pas ce soir » ou « pas encore » : c'est facile pour toi ? Comment aimerais-tu que l'autre réagisse ?
Parler de ses envies et de ses limites : naturel, ou difficile pour toi ?
Y a-t-il un sujet sur l'intimité qu'il vaut mieux aborder tôt, selon toi ?
Pour toi, l'intimité, c'est d'abord se rapprocher, se rassurer, ou montrer son amour ?
La fréquence ou la qualité : qu'est-ce qui compte le plus pour toi ?
Après une dispute, l'envie de proximité revient vite ou il faut du temps ?
Qu'est-ce qui entretient l'attirance avec le temps, selon toi ?
Si on n'a pas les mêmes besoins, comment tu imagines trouver un équilibre ?
Qu'est-ce que tu aimerais que l'autre sache, sans avoir à le dire ? (Le joker est permis.)""".split('\n')
SC_RAW = """Le resto raté|Vous arrivez au restaurant prévu pour votre rendez-vous : il est fermé.|Tu proposes quoi ?|Ce genre d'imprévu, ça t'amuse ou ça te stresse ?
L'addition|Fin du premier dîner, l'addition arrive.|Tu fais quoi ?|Qu'est-ce que ça dit de toi ?
Le silence|Un blanc de 10 secondes dans la conversation.|Tu le combles tout de suite ou tu le laisses passer ?|Un silence gênant, c'est grave ?
Le message|Après le premier rendez-vous, aucun des deux n'a encore écrit.|Tu écris en premier ?|Combien de temps tu attends ?
L'annulation|L'autre annule le deuxième rendez-vous une heure avant, avec une bonne raison.|Ta première réaction ?|Qu'est-ce qui te rassurerait ?
La photo|Un ami te demande : « Montre-moi à quoi ça ressemble ! »|Tu montres une photo ?|Tu en parles déjà à tes amis ?
Le goût bizarre|L'autre adore un plat que tu détestes, et veut absolument te le faire goûter.|Tu goûtes ?|Jusqu'où tu fais un effort pour faire plaisir ?
Le retard|L'autre arrive avec 30 minutes de retard, sans prévenir.|Tu le dis ou tu laisses passer ?|La ponctualité, c'est important pour toi ?
Les amis|Tu rencontres les amis de l'autre pour la première fois. L'un d'eux fait une blague qui te met mal à l'aise.|Tu réagis ?|Tu en parles après ?
La mauvaise journée|L'autre t'appelle après une très mauvaise journée.|Tu écoutes, tu conseilles, ou tu changes les idées ?|Qu'est-ce que tu aimerais, toi, dans ce cas ?
Le téléphone|Pendant votre soirée, l'autre répond à ses messages plusieurs fois.|Ça te dérange ?|Comment tu le dirais ?
Le désaccord|Vous n'êtes pas d'accord sur un sujet d'actualité, et le ton monte un peu.|Tu défends ton avis jusqu'au bout, ou tu laisses tomber ?|Un désaccord, ça te fait peur au début d'une relation ?
Le week-end|L'autre te propose déjà un week-end ensemble.|Trop tôt ou bonne idée ?|De quoi aurais-tu besoin pour te sentir à l'aise ?
L'ex|Au détour d'une conversation, l'autre parle de son ex avec beaucoup d'émotion.|Qu'est-ce que tu ressens ?|Parler des ex, oui ou non ?
La surprise|Tu reçois un petit cadeau inattendu, juste parce que l'autre a pensé à toi.|Comment tu réagis ?|Les petites attentions, ça compte pour toi ?
Les réseaux|Une connaissance commune vous voit ensemble et poste une photo.|Tu es d'accord pour qu'on vous voie en ligne ?|À partir de quand on « officialise » ?
La famille|L'autre te propose de rencontrer ses parents dimanche.|Trop tôt ?|Qu'est-ce qui te ferait dire oui ?
L'exclusivité|Personne n'a encore dit « on est ensemble ».|Tu poses la question, ou tu attends ?|C'est important pour toi de mettre des mots ?
L'argent|L'autre propose un voyage qui dépasse ton budget.|Tu le dis franchement ?|Comment vous trouvez une solution ?
La jalousie|L'autre reçoit beaucoup de messages d'une personne que tu ne connais pas.|Tu demandes, ou tu fais confiance ?|Où est la limite pour toi ?
Le besoin d'espace|L'autre te dit avoir besoin d'un week-end sans nouvelles.|Comment tu le vis ?|Toi aussi, tu as parfois besoin de ça ?
La dispute|Première vraie dispute : chacun rentre chez soi, en colère.|Qui fait le premier pas ?|Comment tu aimerais que ça se règle ?
Le déménagement|Une belle opportunité de travail t'oblige à partir dans une autre ville dans six mois.|Tu en parles quand ?|Est-ce que ça change tout pour toi ?
Le secret|L'autre te confie quelque chose de difficile sur son passé.|Comment tu réagis ?|Qu'est-ce que tu as besoin d'entendre, toi, quand tu te confies ?
Les enfants des autres|Vous gardez ensemble le neveu ou la nièce de l'un de vous pour l'après-midi.|Tu es à l'aise ?|Qu'est-ce que ça te donne envie, ou pas ?
Les habitudes|Tu dors chez l'autre et tu découvres son rythme : réveil très tôt, rangement très strict, ou au contraire grand désordre.|Qu'est-ce qui te gênerait le plus ?|Tu t'adaptes ou tu le dis ?
La maladie|L'autre tombe malade, au lit pour trois jours.|Tu passes, tu écris, ou tu laisses tranquille ?|Et toi, quand tu es malade, tu veux qu'on soit là ?
Le grand projet|L'autre te parle d'un rêve un peu fou : tout quitter pour ouvrir un commerce, ou partir un an à l'étranger.|Tu l'encourages ou tu t'inquiètes ?|Et toi, tu as un rêve comme ça ?
Les valeurs|Vous découvrez une vraie différence sur un sujet important pour vous : la foi, les enfants, l'argent ou le lieu de vie.|Est-ce que ça te fait peur ?|Comment on avance avec une différence pareille ?
Dans un an|Imaginez-vous dans un an, jour pour jour.|Où êtes-vous, qu'est-ce que vous faites ?|Qu'est-ce que tu espères le plus pour nous deux ?""".split('\n')
IDEAS = [("Pique-nique dans un parc",["Campagne","Été","Plage"],True),("Balade au lever ou au coucher du soleil",["Lever de soleil","Coucher de soleil"],True),("Randonnée d'une demi-journée",["Montagne"],True),("Musée ou exposition",["Musée"],True),("Cours de cuisine à deux",["Cuisiner"],True),("Marché du dimanche matin et petit-déjeuner",["Lève-tôt"],True),("Librairie, puis chacun choisit un livre pour l'autre",["Livre"],True),("Cinéma, puis on débriefe le film autour d'un dessert",["Film"],True),("Salon de thé ou café cosy",["Thé","Café"],True),("Bowling, mini-golf ou escape game",["Sortie entre amis"],True),("Patinoire",["Hiver"],True),("Une matinée de bénévolat ensemble",[],True),("Concert",["Musique à fond"],False),("Soirée série avec plats à emporter",["Série","Commander"],False),("Dîner surprise organisé par l'un des deux",["Surprise"],False),("Escapade d'une journée dans une ville proche",["Road trip"],False)]

def deck(prefix, qs): return [{'id':f'{prefix}{i+1}','type':'q','text':q} for i,q in enumerate(qs)]
l1 = deck('l1q',L1q); cc=[{'id':f'cc{i+1}','type':'cc','options':o,'text':f'{o[0]} ou {o[1]} ?'} for i,o in enumerate(CC)]
dv1=[{'id':f'l1d{i+1}','type':'dv','text':q} for i,q in enumerate(DV1)]
dv2=[{'id':f'l2d{i+1}','type':'dv','text':q} for i,q in enumerate(DV2)]
# ordre du niveau 1 : question, ceci ou cela, ... avec une devine toutes les 4 cartes
seq1=[]; qi=ci=di=0
while qi<len(l1) or ci<len(cc) or di<len(dv1):
    for src,idx in (('q',0),('c',0),('q',0),('c',0),('d',0)):
        if src=='q' and qi<len(l1): seq1.append(l1[qi]); qi+=1
        elif src=='c' and ci<len(cc): seq1.append(cc[ci]); ci+=1
        elif src=='d' and di<len(dv1): seq1.append(dv1[di]); di+=1
l2=deck('l2q',L2q); seq2=[]; qi=di=0
while qi<len(l2) or di<len(dv2):
    for _ in range(4):
        if qi<len(l2): seq2.append(l2[qi]); qi+=1
    if di<len(dv2): seq2.append(dv2[di]); di+=1
data={
 'levels':[
  {'id':'l1','emoji':'☕','title':'Premier café','fromDay':1,'cards':seq1},
  {'id':'l2','emoji':'🌱','title':'On se découvre','fromDay':8,'cards':seq2},
  {'id':'l3','emoji':'🔭','title':'On se projette','fromDay':16,'cards':deck('l3q',L3q)},
 ],
 'faith':{'id':'foi','emoji':'🕊️','title':'Foi & valeurs','fromDay':8,'cards':deck('foi',FOI)},
 'intimate':{'id':'int','emoji':'🔒','title':'Plus intime','fromDay':1,'cards':deck('int',INT)},
 'scenarios':[{'id':f'sc{i+1}','type':'sc','title':t,'text':x,'questions':[a,b]} for i,(t,x,a,b) in enumerate(l.split('|') for l in SC_RAW)],
 'ideas':[{'title':t,'trigger':tr,'modest':m} for t,tr,m in IDEAS],
}
assert len(data['scenarios'])==30
json.dump(nbsp(data), open(sys.argv[1],'w'), ensure_ascii=False, indent=1)
print(len(seq1),len(seq2),len(L3q),len(FOI),len(INT))
