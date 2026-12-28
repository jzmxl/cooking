import Foundation

/// A food found in some words.
struct Food { var name: String; var key: String; var next: Int }

enum Foods {
    /// Foods the engine knows by name. Longer names win, so "coconut milk" is never read as "milk".
    static let known: Set<String> = Set("""
    chicken, chicken breast, chicken thigh, chicken wing, chicken leg, chicken drumstick, chicken mince, chicken fillet, chicken tender, whole chicken, \
    chicken stock, chicken stock cube, chicken bouillon, chicken seasoning, beef, beef mince, minced beef, ground beef, mince, mincemeat, beef stock, beef broth, chicken broth, vegetable broth, \
    beef stock cube, steak, sirloin steak, ribeye steak, ribeye, rump steak, flank steak, brisket, short rib, beef short rib, braising steak, stewing beef, \
    oxtail, burger patty, beef patty, meatball, lamb, lamb mince, minced lamb, ground lamb, lamb chop, lamb shank, lamb shoulder, leg of lamb, lamb leg, \
    lamb stock, mutton, goat, turkey, turkey mince, ground turkey, turkey breast, turkey bacon, turkey rasher, duck, duck breast, bacon, pancetta, ham, \
    sausage, chorizo, pepperoni, salami, beef bacon, beef sausage, chicken sausage, pork, pork chop, pork belly, pork mince, pulled pork, prosciutto, \
    veal, liver, kidney, venison, salmon, salmon fillet, smoked salmon, cod, haddock, sea bass, tilapia, tuna, tuna steak, mackerel, sardine, trout, \
    prawn, king prawn, shrimp, crab, crab stick, lobster, squid, calamari, mussel, clam, scallop, anchovy, fish, white fish, fish fillet, fish stock, fish finger, \
    egg, egg yolk, egg white, yolk, milk, whole milk, oat milk, almond milk, coconut milk, soy milk, soya milk, condensed milk, evaporated milk, buttermilk, \
    milk powder, cream, double cream, single cream, heavy cream, whipping cream, whipped cream, sour cream, soured cream, coconut cream, clotted cream, creme fraiche, crème fraîche, \
    cooking cream, butter, unsalted butter, salted butter, garlic butter, peanut butter, almond butter, cocoa butter, ghee, margarine, yoghurt, greek yoghurt, natural yoghurt, plain yoghurt, \
    coconut yoghurt, cheese, cheddar, cheddar cheese, mozzarella, mozzarella cheese, mozzarella ball, parmesan, parmesan cheese, feta, feta cheese, halloumi, ricotta, mascarpone, cream cheese, \
    cottage cheese, goat's cheese, goat cheese, blue cheese, gouda, gruyere, red leicester, paneer, burrata, provolone, brie, boursin, philadelphia, american cheese, cheese slice, \
    monterey jack, pepper jack, cheese sauce, custard, ice cream, \
    flour, plain flour, all purpose flour, all-purpose flour, self raising flour, self-raising flour, self rising flour, bread flour, strong flour, strong bread flour, wholemeal flour, gram flour, chickpea flour, \
    rice flour, almond flour, coconut flour, cornflour, corn flour, cornstarch, corn starch, potato starch, semolina, polenta, cornmeal, baking powder, baking soda, bicarbonate of soda, bicarb, \
    yeast, dried yeast, dry yeast, instant yeast, fast action yeast, sourdough starter, breadcrumb, panko, panko breadcrumb, oat, rolled oat, porridge oat, granola, cornflake, cereal, \
    sugar, caster sugar, granulated sugar, brown sugar, light brown sugar, dark brown sugar, icing sugar, powdered sugar, demerara sugar, white sugar, coconut sugar, honey, hot honey, maple syrup, golden syrup, \
    agave, treacle, molasses, date syrup, jam, nutella, marmalade, caramel, vanilla, vanilla extract, vanilla essence, vanilla bean paste, vanilla paste, vanilla pod, \
    chocolate, dark chocolate, milk chocolate, white chocolate, chocolate chip, chocolate spread, cocoa powder, cocoa, cacao powder, biscoff, biscoff spread, lotus biscoff, biscuit, digestive biscuit, \
    oreo, marshmallow, sprinkles, food colouring, gelatine, gelatin, coffee, instant coffee, espresso, tea, matcha, protein powder, whey protein, \
    rice, basmati rice, basmati, jasmine rice, long grain rice, brown rice, sushi rice, arborio rice, risotto rice, cooked rice, wild rice, orzo, couscous, giant couscous, bulgur wheat, quinoa, pearl barley, \
    pasta, spaghetti, penne, penne pasta, rigatoni, fusilli, linguine, tagliatelle, fettuccine, macaroni, lasagne sheet, lasagna sheet, gnocchi, tortellini, ravioli, farfalle, conchiglie, orecchiette, pappardelle, pasta sheet, \
    noodle, egg noodle, rice noodle, ramen noodle, instant noodle, udon noodle, udon, ramen, glass noodle, vermicelli, soba noodle, \
    bread, white bread, sourdough, sourdough bread, baguette, ciabatta, brioche, brioche bun, burger bun, bun, bread roll, pitta, pitta bread, pita bread, pita, naan, naan bread, roti, chapati, paratha, flatbread, tortilla, tortilla wrap, \
    wrap, corn tortilla, taco shell, bagel, crumpet, croissant, crouton, puff pastry, shortcrust pastry, filo pastry, pastry, pizza dough, pizza base, samosa pastry, spring roll wrapper, spring roll pastry, rice paper, wonton wrapper, tortilla chip, nacho, \
    potato, baby potato, new potato, sweet potato, mashed potato, chip, fries, hash brown, potato waffle, onion, red onion, white onion, brown onion, yellow onion, spring onion, green onion, scallion, shallot, crispy onion, fried onion, \
    onion powder, onion granule, garlic, garlic clove, garlic powder, garlic granule, garlic paste, garlic puree, ginger, ginger garlic paste, garlic ginger paste, garlic and ginger paste, ginger and garlic paste, ginger paste, fresh ginger, ground ginger, root ginger, \
    tomato, cherry tomato, plum tomato, chopped tomato, tinned tomato, canned tomato, crushed tomato, sun dried tomato, sun-dried tomato, sundried tomato, tomato puree, tomato paste, tomato purée, tomato sauce, tomato ketchup, ketchup, passata, pasta sauce, marinara sauce, \
    pepper, red pepper, green pepper, yellow pepper, orange pepper, bell pepper, red bell pepper, green bell pepper, yellow bell pepper, sweet pepper, romano pepper, roasted red pepper, jalapeno, jalapeño, pickled jalapeno, chilli, red chilli, green chilli, bird's eye chilli, dried chilli, kashmiri chilli, \
    scotch bonnet, chilli flake, red pepper flake, chilli powder, kashmiri chilli powder, red chilli powder, chilli oil, crispy chilli oil, chilli crisp, chilli sauce, sweet chilli sauce, chilli paste, chipotle paste, chipotle, sriracha, gochujang, gochugaru, harissa, harissa paste, sambal, \
    hot sauce, buffalo sauce, peri peri sauce, peri peri seasoning, peri-peri sauce, peri-peri seasoning, piri piri seasoning, bbq sauce, barbecue sauce, burger sauce, enchilada sauce, pizza sauce, teriyaki sauce, white sauce, pesto, green pesto, red pesto, hummus, tahini, guacamole, salsa, tzatziki, \
    carrot, celery, celery stick, leek, courgette, zucchini, aubergine, eggplant, mushroom, chestnut mushroom, button mushroom, portobello mushroom, shiitake mushroom, broccoli, tenderstem broccoli, broccolini, cauliflower, cabbage, red cabbage, white cabbage, savoy cabbage, chinese cabbage, napa cabbage, brussels sprout, \
    kale, spinach, baby spinach, lettuce, iceberg lettuce, romaine lettuce, little gem, little gem lettuce, rocket, arugula, watercress, salad, salad leaf, cucumber, radish, beetroot, turnip, parsnip, butternut squash, squash, pumpkin, okra, pak choi, bok choy, bean sprout, beansprout, asparagus, artichoke, fennel, \
    green bean, runner bean, mangetout, sugar snap pea, pea, frozen pea, sweetcorn, corn, corn on the cob, baby corn, avocado, olive, black olive, green olive, caper, gherkin, pickle, pickled onion, sauerkraut, kimchi, seaweed, nori, \
    vegetable, mixed vegetable, frozen vegetable, veg, stir fry vegetable, vegetable stock, vegetable stock cube, stock, stock cube, stock pot, bouillon, broth, bone broth, gravy, gravy granule, oxo cube, maggi cube, \
    chickpea, lentil, red lentil, green lentil, puy lentil, dal, daal, chana dal, toor dal, moong dal, masoor dal, kidney bean, black bean, butter bean, cannellini bean, white bean, pinto bean, haricot bean, baked bean, refried bean, edamame, tofu, tempeh, \
    lemon, lemon juice, lemon zest, lime, lime juice, lime zest, orange, orange juice, orange zest, apple, green apple, apple juice, apple sauce, banana, strawberry, blueberry, raspberry, blackberry, mixed berry, berry, cherry, grape, mango, mango chutney, pineapple, pineapple juice, peach, pear, plum, kiwi, watermelon, \
    pomegranate, pomegranate seed, pomegranate molasses, fig, medjool date, dates, raisin, sultana, cranberry, dried cranberry, apricot, dried apricot, coconut, desiccated coconut, coconut flake, coconut water, \
    almond, flaked almond, ground almond, cashew, cashew nut, peanut, walnut, pecan, pistachio, hazelnut, macadamia, pine nut, mixed nut, nut, sesame seed, sunflower seed, pumpkin seed, chia seed, flaxseed, poppy seed, \
    oil, olive oil, extra virgin olive oil, vegetable oil, sunflower oil, rapeseed oil, canola oil, coconut oil, sesame oil, toasted sesame oil, avocado oil, garlic oil, truffle oil, cooking oil, oil spray, cooking spray, spray oil, \
    vinegar, white vinegar, white wine vinegar, red wine vinegar, apple cider vinegar, cider vinegar, balsamic vinegar, balsamic glaze, balsamic, rice vinegar, rice wine vinegar, malt vinegar, black vinegar, rice wine, shaoxing wine, mirin, white wine, red wine, cooking wine, \
    soy sauce, light soy sauce, dark soy sauce, low sodium soy sauce, light soy, dark soy, tamari, oyster sauce, fish sauce, hoisin sauce, hoisin, worcestershire sauce, worcester sauce, black bean sauce, miso, miso paste, white miso, msg, \
    mayonnaise, mayo, light mayo, kewpie mayo, garlic mayo, mustard, dijon mustard, dijon, english mustard, wholegrain mustard, mustard powder, mustard seed, mustard oil, relish, horseradish, tamarind, tamarind paste, mint sauce, curry paste, tikka paste, thai curry paste, red curry paste, green curry paste, tikka masala paste, \
    salt, sea salt, table salt, kosher salt, pink salt, garlic salt, celery salt, onion salt, black pepper, white pepper, ground black pepper, cracked black pepper, peppercorn, black peppercorn, sichuan peppercorn, seasoning, all purpose seasoning, all-purpose seasoning, everyday seasoning, cajun seasoning, cajun, \
    italian seasoning, taco seasoning, fajita seasoning, jerk seasoning, lemon pepper, old bay, steak seasoning, bbq seasoning, mixed spice, five spice, chinese five spice, chinese 5 spice, spice, mixed herb, herb, paprika, smoked paprika, sweet paprika, cumin, ground cumin, cumin seed, cumin powder, \
    jeera, coriander, ground coriander, fresh coriander, coriander powder, coriander seed, coriander leaf, dhania, cilantro, turmeric, turmeric powder, haldi, garam masala, curry powder, curry leaf, chaat masala, tandoori masala, tikka masala, biryani masala, chicken masala, tikka seasoning, tandoori seasoning, fenugreek, \
    fenugreek leaf, kasuri methi, methi, cardamom, cardamom pod, green cardamom, black cardamom, cinnamon, cinnamon stick, ground cinnamon, clove, star anise, nutmeg, allspice, bay leaf, saffron, sumac, za'atar, zaatar, ras el hanout, cayenne, cayenne pepper, fennel seed, nigella seed, carom seed, ajwain, asafoetida, hing, \
    parsley, flat leaf parsley, basil, thai basil, basil leaf, oregano, thyme, rosemary, sage, mint, mint leaf, dill, chive, tarragon, lemongrass, kaffir lime leaf, lime leaf, water, cold water, hot water, warm water, boiling water, pasta water, starchy pasta water, ice, ice cube, ice water, \
    crisp, popcorn, pretzel, cracker, cream cracker, sponge finger, ladyfinger, madeira cake, jelly, coke, cola, lemonade, sparkling water, soda water, yorkshire pudding, stuffing, coleslaw, dumpling, gyoza, falafel, tteokbokki, rice cake, seitan
    """.replacingOccurrences(of: "\n", with: "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })

    static let describing: Set<String> = Set("""
    fresh freshly dried dry frozen chopped sliced diced minced grated crushed finely roughly thinly thickly ground boneless skinless bone-in skin-on raw cooked uncooked leftover ripe \
    softened melted soft cold warm hot cooled boiling toasted roasted smoked tinned canned large small medium medium-sized big extra lean thick thin shredded peeled deseeded cubed organic free-range free range \
    plain unsalted salted low-fat full-fat low-sodium light good quality chunky crunchy crispy pickled mashed cracked whole halved quartered beaten zested juiced drained rinsed washed trimmed plump juicy nice \
    red green yellow white brown black baby mini king jumbo mixed favourite favorite homemade more extra-virgin crumbled torn dessicated desiccated sweet spicy mild silken firm streaky unsmoked kashmiri pre-cooked precooked lovely beautiful
    """.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))

    private static let tails: Set<String> = ["powder", "paste", "sauce", "stock", "broth", "seed", "leaf", "cube", "flake", "puree", "juice", "zest", "granule", "breast", "thigh", "fillet", "mince", "wing", "leg",
        "drumstick", "chop", "steak", "syrup", "extract", "oil", "vinegar", "cream", "cheese", "bean", "stick", "seasoning", "masala", "pod", "chunk", "strip", "spread", "bun", "wrap", "slice", "stalk", "stem", "dressing", "chutney", "crumb", "milk", "flour", "bread", "noodle"]
    private static let cuts: Set<String> = ["breast", "thigh", "wing", "leg", "drumstick", "mince", "fillet", "tender", "chop", "shank", "shoulder", "clove", "leaf", "juice", "zest", "yolk", "white", "stick",
        "cube", "chunk", "strip", "slice", "sheet", "ball", "stalk", "stem", "steak", "rib"]
    private static let family: [String: Set<String>] = [
        "pasta": ["spaghetti", "penne", "rigatoni", "fusilli", "linguine", "tagliatelle", "fettuccine", "macaroni", "farfalle", "conchiglie", "orecchiette", "pappardelle", "orzo", "tortellini"],
        "cheese": ["cheddar", "mozzarella", "parmesan", "feta", "gouda", "gruyere", "red leicester", "provolone", "monterey jack", "halloumi", "paneer", "brie"],
        "meat": ["chicken", "beef", "lamb", "steak", "mince", "turkey", "chicken thigh", "chicken breast", "beef mince", "lamb mince", "minced beef", "mutton"],
        "mince": ["minced beef", "ground beef", "minced lamb", "ground lamb", "beef mince", "lamb mince", "chicken mince", "turkey mince"],
        "beef": ["mince", "steak"], "fish": ["salmon", "cod", "haddock", "sea bass", "tilapia", "tuna", "trout"], "noodle": ["udon", "ramen", "vermicelli"],
        "vegetable": ["veg"], "yolk": ["egg yolk"], "shrimp": ["prawn", "king prawn"], "spring onion": ["scallion", "green onion"], "cornflour": ["cornstarch", "corn flour", "corn starch"],
        "chilli": ["jalapeno", "scotch bonnet"], "stock": ["broth", "bone broth"], "bun": ["brioche"], "coriander": ["cilantro"], "mayo": ["mayonnaise"], "ketchup": ["tomato ketchup"],
        "lettuce": ["little gem"], "chip": ["fries"], "oil": ["ghee"], "tomato puree": ["tomato paste", "tomato purée"], "biscuit": ["biscoff", "oreo"],
        "crème fraîche": ["creme fraiche"], "soy sauce": ["light soy", "dark soy"], "black pepper": ["pepper", "cracked pepper"], "salt": ["sea salt"],
    ]
    /// Things nobody measures out loud. No amount is not worth a warning.
    static let unmeasured: Set<String> = ["salt", "pepper", "black pepper", "water", "ice", "oil", "olive oil", "vegetable oil", "sunflower oil", "cooking spray", "oil spray", "spray oil", "cooking oil", "sea salt",
        "boiling water", "cold water", "hot water", "pasta water", "ice cube", "white pepper", "cracked black pepper"]

    static let spices: Set<String> = ["paprika", "smoked paprika", "sweet paprika", "cumin", "ground cumin", "cumin seed", "ground coriander", "coriander powder", "turmeric", "garam masala", "curry powder", "chilli powder",
        "kashmiri chilli powder", "red chilli powder", "chilli flake", "garlic powder", "onion powder", "garlic granule", "onion granule", "oregano", "mixed herb", "italian seasoning", "cajun seasoning", "taco seasoning", "fajita seasoning",
        "cinnamon", "ground cinnamon", "ground ginger", "cayenne", "cayenne pepper", "tandoori masala", "tikka masala", "chaat masala", "biryani masala", "all purpose seasoning", "five spice", "allspice", "nutmeg", "cardamom", "peri peri seasoning"]

    /// The longest known food starting exactly at `i`.
    static func match(_ t: [Tok], _ i: Int) -> (key: String, next: Int)? {
        guard i < t.count, i >= 0, t[i].isWord || t[i].isNumber else { return nil }
        for n in stride(from: min(5, t.count - i), through: 1, by: -1) {
            let w = t[i..<(i + n)]
            guard w.allSatisfy({ $0.isWord || $0.isNumber }) else { continue }
            var parts = w.map(\.l)
            if known.contains(parts.joined(separator: " ")) { parts[n - 1] = singular(parts[n - 1]); let k = parts.joined(separator: " "); return (known.contains(k) ? k : w.map(\.l).joined(separator: " "), i + n) }
            parts[n - 1] = singular(parts[n - 1])
            if parts[0] == "chili" || parts[0] == "chile" { parts[0] = "chilli" }
            if parts.count > 1, parts[1] == "chili" { parts[1] = "chilli" }
            let k = parts.joined(separator: " ")
            if known.contains(k) { return (k, i + n) }
        }
        return nil
    }

    /// A food with its describing words: "boneless chicken thighs", "finely chopped parsley".
    static func find(_ t: [Tok], _ i: Int) -> Food? {
        var k = i
        while k < t.count, k - i < 7 {
            if var m = match(t, k) {
                // "tomato and garlic pasta sauce" style endings the list doesn't know.
                if m.next < t.count, ["pistachio", "hazelnut", "almond", "cashew", "biscoff", "chocolate", "coconut", "cashew nut"].contains(m.key), ["cream", "milk", "spread", "butter"].contains(t[m.next].l) {
                    m = (m.key + " " + t[m.next].l, m.next + 1)
                } else if m.next < t.count, tails.contains(singular(t[m.next].l)), !["cream", "chop", "slice", "strip", "spread", "stem", "wrap", "milk"].contains(t[m.next].l),
                   !(k > 0 && t[k - 1].l == "to") {
                    m = (m.key + " " + singular(t[m.next].l), m.next + 1)
                }
                let name = t[i..<m.next].filter { !["nice", "lovely", "beautiful", "favourite", "favorite", ","].contains($0.l) }
                return Food(name: RecipeEngineText.clean(text(name).lowercased()), key: m.key, next: m.next)
            }
            if t[k].isWord, describing.contains(t[k].l) || t[k].l == "and" && k > i && k + 1 < t.count && describing.contains(t[k + 1].l) { k += 1; continue }
            if t[k].l == ",", k > i, k + 1 < t.count, describing.contains(t[k + 1].l) || match(t, k + 1) != nil { k += 1; continue }
            return nil
        }
        return nil
    }

    static func same(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        let (s, l) = a.count < b.count ? (a, b) : (b, a)
        if related(s, l) || related(l, s) { return true }
        let sw = s.split(separator: " ").map(String.init), lw = l.split(separator: " ").map(String.init)
        guard lw.count > sw.count else { return false }
        // The caption says "tamarind", the video says "tamarind sauce".
        if ["tamarind", "hoisin", "teriyaki", "sriracha", "bbq", "gochujang"].contains(s), [s + " sauce", s + " paste"].contains(l) { return true }
        if lw.starts(with: sw), lw.dropFirst(sw.count).allSatisfy(cuts.contains) { return true }
        // "cream" is the "double cream" already listed; "pepper" and "sauce" are too loose for that.
        if lw.suffix(sw.count) == sw[...], !["pepper", "sauce", "stock", "powder", "paste", "butter", "milk", "onion powder", "bean", "seasoning", "potato", "vinegar", "water", "ice", "salt", "cream cheese"].contains(s) {
            return !(s == "cheese" && lw.contains("cream")) && !(s == "cream" && lw[0] == "ice") && !(s == "onion" && ["spring", "green", "crispy", "pickled", "fried"].contains(lw[0]))
        }
        guard lw.suffix(sw.count) == sw[...] else { return false }
        switch s {
        case "butter": return ["unsalted butter", "salted butter"].contains(l)
        case "milk": return l == "whole milk"
        case "stock": return true
        case "water": return !l.contains("pasta") && !l.contains("coconut")
        case "potato": return l != "sweet potato"
        default: return false
        }
    }
    private static func related(_ g: String, _ k: String) -> Bool {
        guard let f = family[g] else { return false }
        if g == "beef" { return k == "mince" || k.hasSuffix("steak") && k != "tuna steak" }
        return f.contains(k) || f.contains { k.hasPrefix($0 + " ") || k.hasSuffix(" " + $0) }
    }
}

enum RecipeEngineText {
    /// "a handful" and "spinach" to "a handful of spinach", but "50 g butter".
    static func phrase(_ amount: String, _ name: String) -> String {
        guard !amount.isEmpty else { return name }
        let last = Units.all[amount.split(separator: " ").last.map { $0.lowercased() } ?? ""]
        return amount + (last?.kind == .vague || last?.kind == .piece ? " of " : " ") + name
    }
    static func clean(_ s: String) -> String {
        s.replacingOccurrences(of: " +", with: " ", options: .regularExpression).replacingOccurrences(of: " ,", with: ",").trimmed
    }
}
