@testable import RecipeEngine

func say(_ s: String) -> [TimedText] { [TimedText(s, start: 0, end: Double(s.split(separator: " ").count) * 0.35)] }

enum Samples {
    static let pasta = say("""
    You need to try this garlic butter chicken pasta. So first of all I'm gonna slice up two chicken breasts and season them with salt, pepper and a teaspoon of paprika. \
    Then heat a tablespoon of olive oil in a pan and fry the chicken for about six minutes until it's golden. Take the chicken out and set it aside. \
    Now in the same pan we're going to add fifty grams of butter and four cloves of garlic, just let that cook for a minute, it smells unreal guys. \
    Next pour in two hundred mils of double cream and a handful of parmesan. Give it a stir and let it simmer for three to four minutes. \
    Meanwhile cook two hundred and fifty grams of penne according to the packet. Then add the pasta and the chicken back into the sauce, mix it all together and serve with some fresh parsley. \
    Honestly it's so good. Follow me for more easy recipes.
    """)
    /// No punctuation at all, as the older recogniser writes.
    static let curry = say("""
    today we're making a quick chicken curry so start by heating two tablespoons of ghee in a pan then add one large onion and cook it for ten minutes until golden brown \
    then I'm adding a tablespoon of ginger garlic paste and two chopped tomatoes now add half a teaspoon of turmeric one teaspoon of cumin and two teaspoons of garam masala \
    then I'm gonna throw in five hundred grams of boneless chicken thighs and cook it for five minutes then add a cup of water cover it and leave it to simmer for twenty minutes \
    and then finish it with some fresh coriander and serve with basmati rice
    """)
    static let brownies = say("""
    These are the fudgiest brownies ever. Preheat your oven to 180 degrees. Melt 200 grams of dark chocolate with 150 grams of butter in the microwave. \
    In a separate bowl, whisk three eggs with 250 grams of caster sugar until it's pale and fluffy. Fold in the melted chocolate, and then sift in 100 grams of plain flower and 30 grams of cocoa powder. \
    Pour it into a lined baking tin and bake it for 25 minutes. Once they've cooled, cut them into squares. Makes 16 brownies.
    """)
    static let caption = """
    Crispy chilli beef 🌶️🔥 better than the takeaway!

    Ingredients (serves 2):
    • 400g sirloin steak, thinly sliced
    • 4 tbsp cornflour
    • 1 red pepper, sliced
    • 3 garlic cloves, minced
    • 1 thumb ginger
    • Salt & pepper to taste
    For the sauce:
    • 3 tbsp soy sauce
    • 2 tbsp honey
    • 1½ tbsp rice vinegar
    • 2 tbsp sweet chilli sauce

    Method:
    1. Toss the steak in the cornflour with salt and pepper.
    2. Fry in hot oil for 3-4 minutes until crispy, then set aside.
    3. Fry the pepper, garlic and ginger for 2 minutes.
    4. Mix the sauce ingredients, pour into the pan and simmer until sticky. Add the beef back in and toss well. Serve with rice.

    #chillibeef #fakeaway #tiktokfood @jamiecooks
    """
    static let squashed = "Easy honey garlic salmon 😍 Ingredients: 2 salmon fillets 3 tbsp honey 2 tbsp soy sauce 4 garlic cloves 1 tbsp butter Method: Mix the honey, soy sauce and garlic. Fry the salmon for 4 minutes each side. Pour over the sauce and simmer for 2 mins. #salmon #easydinner"

    /// Music only, amounts popping up one after another, with a watermark all the way through.
    static var overlay: [ScreenFrame] {
        let shows: [(Double, Double, [ScreenLine])] = [
            (0, 3, [ScreenLine("CREAMY TOMATO ORZO", y: 0.3, height: 0.08)]),
            (3, 6, [ScreenLine("1 onion", y: 0.4)]), (6, 9, [ScreenLine("3 garlic cloves", y: 0.4)]),
            (9, 12, [ScreenLine("Fry for 5 mins", y: 0.4)]), (12, 15, [ScreenLine("300g", y: 0.4), ScreenLine("orzo", y: 0.45)]),
            (15, 18, [ScreenLine("400g tin chopped tomatoes", y: 0.4)]), (18, 21, [ScreenLine("500ml vegetable stock", y: 0.4)]),
            (21, 25, [ScreenLine("Simmer 10 mins, stirring often", y: 0.4)]), (25, 28, [ScreenLine("Handful of spinach", y: 0.4)]), (28, 31, [ScreenLine("50g parmesan", y: 0.4)]),
        ]
        return stride(from: 0.0, to: 31, by: 0.5).map { t in
            ScreenFrame(time: t, lines: [ScreenLine("TikTok", x: 0.05, y: 0.05, height: 0.03), ScreenLine("@orzo.queen", x: 0.05, y: 0.09, height: 0.02)]
                + shows.filter { $0.0 <= t && t < $0.1 }.flatMap(\.2))
        }
    }
}

extension Samples {
    static let messy = say("""
    Hey guys, welcome back. So if you're looking for a quick dinner then these peri peri chicken wraps are going to change your life. Okay so what you want to do first is get your chicken thighs, about 600 grams, and we're just gonna chuck them in a bowl. \
    Now for the marinade, you want two tablespoons of olive oil, a tablespoon of smoked paprika, one teaspoon of garlic powder, a teaspoon of oregano, the juice of one lemon, and a good pinch of salt. Mix that all up until the chicken's nicely coated and leave it in the fridge for at least half an hour, overnight if you can. \
    Right, get your pan nice and hot and you're going to cook these for about 5 to 6 minutes on each side. While they're cooking, let's make the sauce. So it's three tablespoons of mayo, one tablespoon of sriracha and a squeeze of lime. Give that a mix. \
    Then you want to warm up your tortilla wraps, add some lettuce, add your chicken, drizzle over the sauce, wrap it up and that's it. Oh my god. Look at that. Make sure you save this for later and follow for part two.
    """)
    static let baking = say("""
    Here's how to make the softest cinnamon rolls. In a bowl add 250 millilitres of warm milk, seven grams of yeast and a tablespoon of sugar and leave it for ten minutes until it's frothy. Add in one egg, 60 grams of melted butter, 500 grams of strong bread flour and half a teaspoon of salt. \
    Knead it for eight to ten minutes until smooth. Cover it with a damp tea towel and let it rise for an hour and a half. Roll it out into a rectangle, spread on 80 grams of softened butter and sprinkle over 100 grams of brown sugar and two tablespoons of cinnamon. \
    Roll it up tightly, slice into 12 pieces and place them into a baking dish. Bake at 350 degrees fahrenheit for 25 minutes. For the icing, whisk together 100 grams of cream cheese, 50 grams of butter and 200 grams of icing sugar. Spread it over while they're still warm and enjoy.
    """)
    static let terse = say("""
    Butter chicken. 800 grams of chicken breast. Two tablespoons of yogurt. One tablespoon of tandoori masala. Mix. Fry on high heat for eight minutes. In goes 50 grams of butter. One onion, diced. Four cloves of garlic. Cook it down for 5 minutes. 400 grams of passata. 100 mils of cream. Chicken goes back in. Simmer for 15 minutes. Done.
    """)
    static let chat = say("I can't believe what happened at work today. So my manager comes over and he's like, can you stay late, and I said no thanks. Anyway let me know in the comments what you would have done.")
    static let mixed = VideoNotes(speech: say("Fry off your onions and garlic. Then add the mince and brown it off. Add your spices and tomato puree, cook for two minutes. Pour in the chopped tomatoes and kidney beans and let it simmer for 30 minutes. Finish with a square of dark chocolate."),
        screen: [(0.0, "The BEST chilli con carne"), (4, "2 onions & 3 garlic cloves"), (8, "500g beef mince"), (12, "2 tsp cumin, 1 tsp chilli powder"), (15, "2 tbsp tomato puree"), (19, "2 x 400g tins chopped tomatoes"), (22, "1 tin kidney beans"), (28, "20g dark chocolate")].flatMap { s in
            [0.0, 0.5, 1, 1.5, 2].map { ScreenFrame(time: s.0 + $0, lines: [ScreenLine("@bigdavecooks", y: 0.05, height: 0.02), ScreenLine(s.1, y: 0.3, height: 0.05)]) } })
    static let listCard: VideoNotes = {
        let list = ["Ingredients:", "200g milk chocolate", "100g kataifi pastry", "3 tbsp pistachio cream", "1 tbsp tahini", "30g butter"]
        var frames: [ScreenFrame] = []
        for n in 0..<40 {
            let t = Double(n) / 2
            var lines: [ScreenLine] = []
            if t < 3 { lines = [ScreenLine("Viral Dubai Chocolate Bar", y: 0.2, height: 0.07)] }
            else if t < 8 { for (k, l) in list.enumerated() { lines.append(ScreenLine(l, y: 0.3 + 0.06 * Double(k), height: 0.03)) } }
            else if t < 12 { lines = [ScreenLine("Toast the pastry in butter", y: 0.4), ScreenLine("until golden", y: 0.45)] }
            else if t < 16 { lines = [ScreenLine("Mix with pistachio cream & tahini", y: 0.4)] }
            else { lines = [ScreenLine("Chill for 1 hour", y: 0.4)] }
            frames.append(ScreenFrame(time: t, lines: lines))
        }
        return VideoNotes(screen: frames)
    }()
}

/// Written after the engine was first tuned, to see how it does on videos it wasn't shaped around.
extension Samples {
    static let unseen: [(String, VideoNotes)] = [
        ("american", VideoNotes(speech: say("""
        This is the easiest one pan dinner you'll ever make. Start with a pound of ground beef. Cook that down until it's no longer pink, then drain off the fat. Toss in half an onion, diced, and two minced garlic cloves. \
        Let those soften for like three minutes. Add in a tablespoon of taco seasoning, one can of black beans, a cup of rice and two cups of beef broth. Bring it to a boil, cover, reduce the heat and simmer for 18 minutes. \
        Turn off the heat, top with a cup of shredded cheddar cheese and put the lid back on until it melts. Garnish with green onions and sour cream. That's dinner, y'all.
        """))),
        ("desi", VideoNotes(speech: say("""
        Assalamu alaikum everyone, today I'm going to show you how to make chicken karahi. In a karahi I've added half a cup of oil and once that's hot I'm going to add in one kilo of chicken on the bone. We're going to fry this on a high flame for around ten minutes until it changes colour. \
        Now I'll add one tablespoon of ginger garlic paste, one teaspoon of salt, one teaspoon of red chilli powder, half a teaspoon of turmeric and a teaspoon of crushed coriander seeds. Then add in six tomatoes, cut in half, cover and cook for fifteen minutes. \
        Once the tomatoes have softened, you want to remove the skins with tongs and mash them down. Add four tablespoons of yoghurt and keep stirring until the oil separates. Finish off with green chillies, julienned ginger, some garam masala and fresh coriander. Serve it with hot naan.
        """))),
        ("airfryer", VideoNotes(speech: say("""
        Stop buying frozen chips and do this instead. Peel and cut four large potatoes into chips, soak them in cold water for 30 minutes, then dry them really well. Toss them with one tablespoon of oil, a teaspoon of paprika and some salt. \
        Air fry at 200 degrees for 20 minutes, shaking halfway through. While they're in there I'm mixing up a quick garlic mayo, that's just four tablespoons of mayonnaise, one crushed garlic clove and a squeeze of lemon juice. How good do they look?
        """))),
        ("overnight", VideoNotes(speech: say("""
        High protein overnight oats. So you're gonna need 50 grams of oats, one scoop of protein powder, a tablespoon of chia seeds, 150 mil of milk and 100 grams of Greek yogurt. Mix it all together in a jar, top it with some berries and a drizzle of honey, stick it in the fridge overnight and breakfast is sorted. It's got 35 grams of protein.
        """))),
        ("captionProse", VideoNotes(caption: "One pot lemon chicken & rice 🍋🍗 so simple!\n\n6 chicken thighs\n2 tsp oregano\n1 lemon - juice and zest\n300g basmati rice\n600ml chicken stock\n1 onion, finely diced\nHandful of parsley\n\nMarinate the chicken in the lemon, oregano and salt for 20 mins. Sear skin side down for 6 mins then remove. Soften the onion, add the rice & stock, sit the chicken on top. Bake covered at 180C for 35 mins. Scatter over parsley.\n\nServes 4 | 520 kcal each\n#onepot #chickenandrice")),
        ("captionUS", VideoNotes(caption: "VIRAL COTTAGE CHEESE FLATBREAD\nWhat you need:\n- 1 cup cottage cheese\n- 2 eggs\n- 1/2 tsp garlic powder\n- 1/4 cup shredded mozzarella\nHow to make it:\n- Blend the cottage cheese and eggs until smooth\n- Spread onto a lined baking tray\n- Bake at 350F for 35-40 min\n- Let cool for 10 min before peeling off the paper\nMacros: 180 cal, 25g protein")),
        ("subtitled", VideoNotes(speech: [TimedText("Melt 50 grams of butter in a large pan.", start: 0, end: 3), TimedText("Add 2 sliced leaks and cook gently for 10 minutes.", start: 3, end: 7), TimedText("Stir in 500 millilitres of stock and 3 diced potatoes.", start: 7, end: 11), TimedText("Simmer for 20 minutes, then blend until smooth.", start: 11, end: 15)],
            screen: [(0.0, "Melt 50 grams of"), (1.5, "butter in a large pan"), (3, "Add 2 sliced leeks"), (5, "and cook gently for"), (6, "10 minutes"), (7, "Stir in 500"), (9, "millilitres of stock"), (10, "and 3 diced potatoes"), (11, "Simmer for 20 minutes"), (13, "then blend until smooth")].map { ScreenFrame(time: $0.0, lines: [ScreenLine($0.1, y: 0.7), ScreenLine("LEEK & POTATO SOUP", y: 0.15, height: 0.07)]) })),
        ("shoutyscreen", VideoNotes(screen: {
            var f: [ScreenFrame] = []
            let s: [(String, Double)] = [("5 INGREDIENT CHICKEN TRAYBAKE", 3), ("CHICKEN THIGHS", 2), ("OLIVE OIL + SALT", 2), ("2 PEPPERS", 2), ("1 RED ONION", 2), ("ROAST 200°C 35 MINS", 3), ("ADD FETA", 2), ("5 MORE MINUTES", 2)]
            var t = 0.0
            for (x, d) in s { for k in 0..<Int(d * 2) { f.append(ScreenFrame(time: t + Double(k) / 2, lines: [ScreenLine(x, y: 0.4, height: 0.06), ScreenLine("d TikTok", y: 0.9, height: 0.03)])) }; t += d }
            return f
        }())),
        ("vlog", VideoNotes(speech: say("Come with me to try the new burger place in town. We ordered the double cheeseburger and the loaded fries, it was about twenty pounds. The chicken was a bit dry but the milkshake was unreal. I'd give it a seven out of ten."))),
    ]
}

/// Word for word what Apple's reader made of a spoken test video, run-on sentences and mishearings included.
extension Samples {
    static let realReader = say("You need to try this garlic butter, chicken pasta so first of all I'm gonna slice up two chicken breasts and seasoned them with salt pepper and a teaspoon of paprika then heat a tablespoon of olive oil in a pan and fry the chicken for about six minutes until it's golden take the chicken out and set it aside now in the same pan we are going to add 50 g of butter and four cloves of garlic. Just let that cook for a minute. It smells unreal pour in 200 mils of double cream and a handful of Parmesan. Give it a stir and let it simmer for 3 to 4 minutes meanwhile, book 250 g of pen according to the packet then add the pasta and the chicken back into the sauce. Mix it all together and serve with some fresh parsley.")
}

extension Samples {
    /// More spoken recipes, exactly as Apple's reader wrote them.
    static let heard: [(String, String)] = [
        ("american", "This is the easiest one pan dinner you'll ever make start with a pound of ground beef cook that down until it's no longer pink then drain off the fat toss in half an onion, diced and two minced garlic cloves. Let those soften for like three minutes and in a tablespoon of taco seasoning, one can of black beans, a cup of rice and 2 cups of beef broth bring it to a boil cover reduce the heat and simmer for 18 minutes. Turn off the heat top with a cup of shredded cheddar cheese and put the lid back on until it melts garnished with green onions and sour cream that's dinner y'all."),
        ("desi", "Assalamu Alaykum everyone today I'm going to show you how to make chicken Karahi in a car. I've added half a cup of oil and once that's hot. I'm going to add in 1 kg of chicken on the bone. We are going to fry this on a high flame for around 10 minutes until it changes color now I add 1 tablespoon of ginger garlic paste 1 teaspoon of salt 1 teaspoon of red chili powder half a teaspoon of turmeric and a teaspoon of crushed coriander seeds then add in six tomatoes cut in half cover and cook for 15 minutes once the tomatoes have softened you want to remove the skins with toms and mash them down. Add 4 tablespoons of yogurt and keep stirring until the oil separates finish off with green chilies Julianne ginger, some garlic masala, and fresh coriander serve it with hot naan."),
        ("messy", "Hey guys, welcome back so if you're looking for a quick dinner, then these Perry Perry chicken wraps are going to change your life. OK so what you want to do first is get your chicken thighs about 600 g and we are just gonna chuck them in a bowl now for the marinade you want 2 tablespoons of olive oil, a tablespoon of smoked paprika, 1 teaspoon of garlic powder, a teaspoon of oregano, the juice of one lemon and a good pinch of salt mix that all up until the chicken's nicely coated and leave it in the fridge for at least half an hour overnight if you can get your pan nice and hot and you're going to cook these for about 5 to 6 minutes on each side while they're cooking let's make the sauce so it's 3 tablespoons of mayo, 1 tablespoon of Sriracha and a squeeze of lime. Give that a mix then you want to warm up your tortilla wraps. Add some lettuce add your chicken drizzle over the sauce, wrap it up and that's it. Oh my God look at that make sure you save this for later and follow for part two"),
        ("brownies", "These are the fuzzies brownies ever preheat your oven to 180° melt 200 g of dark chocolate with 150 g of butter in the microwave in a separate bowl whisk three eggs with 250 g of castor sugar until it's pale and fluffy, fold in the melted chocolate and then sift in 100 g of plain flour and 30 g of cocoa powder pour it into a line baking tin and bake it for 25 minutes once they've cooled cut them into squares make 16 brownies"),
        ("baking", "Here's how to make the softest cinnamon rolls in a bowl add 250 mL of warm milk 7 g of yeast and a tablespoon of sugar and leave it for 10 minutes until it's frosty. Add in one egg 60 g of melted butter 500 g of strong bread, flour and half a teaspoon of salt. Need it for 8 to 10 minutes until smooth. Cover it with a damp tea towel and let it rise for an hour and a half roll it out into a rectangle spread on 80 g of softened butter and sprinkle over 100 g of brown sugar and 2 tablespoons of cinnamon roll it up tightly slice into 12 pieces and place them into a baking dish bake at 350°F for 25 minutes for the icing whisk together 100 g of cream cheese 50 g of butter and 200 g of icing sugar spread it over while there's still warm and enjoy."),
    ]
}
