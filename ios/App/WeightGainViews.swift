import SwiftUI
import TrainingCore

/// How the weight of someone who wants to gain is moving, and what to do about it.
struct WeightGainCard: View {
    let data: TrainingData
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(language.text("Gaining weight", "Քաշի ավելացում")).font(.headline)
            if let gain = WeightGain(data: data) {
                Label(verdict(gain), systemImage: symbol(gain.pace)).font(.subheadline.weight(.semibold)).foregroundStyle(gain.pace == .onTrack ? Color.success : .primary)
                    .accessibilityIdentifier("gain-pace")
                VStack(spacing: 8) {
                    if let weekly = gain.weekly { fact(language.text("Your pace", "Քո տեմպը"), perWeek(language.number(weekly, digits: 2, signed: true))) }
                    fact(language.text("Aim for", "Նպատակը"), perWeek("+\(language.number(gain.target.lowerBound, digits: 2))–\(language.number(gain.target.upperBound, digits: 2))"))
                    fact(language.text("Protein", "Սպիտակուց"), language.text("\(gain.protein.lowerBound)–\(gain.protein.upperBound) g a day", "օրական \(gain.protein.lowerBound)–\(gain.protein.upperBound) գ"))
                    if let sleep { fact(language.text("Sleep, 7-day average", "Քուն՝ 7 օրվա միջինը"), "\(language.number(sleep, digits: 1)) \(language.text("h", "ժ"))") }
                }.font(.subheadline)
            } else {
                Text(language.text("Log your weight to see your pace and protein target.", "Գրանցիր քաշդ՝ տեմպդ և սպիտակուցի նպատակը տեսնելու համար։")).font(.subheadline).foregroundStyle(Color.secondaryText)
            }
            NavigationLink { WeightGainGuideView(data: data, language: language) } label: {
                HStack { Text(language.text("How to build up", "Ինչպես զանգված հավաքել")); Spacer(); DisclosureChevron() }.frame(minHeight: 44).contentShape(Rectangle())
            }.accessibilityIdentifier("gain-guide")
        }.card()
    }

    private func fact(_ title: String, _ value: String) -> some View { LabeledContent(title) { Text(value).monospacedDigit() } }

    private func perWeek(_ value: String) -> String { "\(value) \(language.kilogramUnit)" + language.text(" a week", "՝ շաբաթական") }

    private var sleep: Double? {
        let first = MetricService.day(Date().addingTimeInterval(-6 * 86_400))
        let nights = data.series(.sleep, field: "hours").filter { $0.day >= first }.map(\.value)
        return nights.count < 3 ? nil : nights.reduce(0, +) / Double(nights.count)
    }

    private func symbol(_ pace: WeightGain.Pace) -> String {
        switch pace {
        case .unknown: "scalemass"
        case .slow: "fork.knife"
        case .onTrack: "checkmark.circle.fill"
        case .fast: "tortoise.fill"
        }
    }

    private func verdict(_ gain: WeightGain) -> String {
        switch gain.pace {
        case .unknown: language.text("Weigh in a few mornings a week. Your pace shows after two weeks.", "Կշռվիր շաբաթը մի քանի առավոտ։ Տեմպդ կերևա երկու շաբաթից։")
        case .slow: language.text("Too slow. Eat about 200–300 kcal more a day.", "Դանդաղ է։ Օրական կեր մոտ 200–300 կկալ ավելի։")
        case .onTrack: language.text("On track. Keep eating this way.", "Ճիշտ տեմպ է։ Շարունակիր այսպես սնվել։")
        case .fast: language.text("Faster than useful: the extra is mostly fat. Eat about 200 kcal less a day.", "Պետք եղածից արագ է․ ավելցուկը հիմնականում ճարպ է։ Օրական կեր մոտ 200 կկալ պակաս։")
        }
    }
}

/// What the research says for lean people who want to build muscle, and how sure it is.
struct WeightGainGuideView: View {
    let data: TrainingData
    let language: TrainingLanguage

    private struct Step: Identifiable { let id: Int; let symbol, title, text: String; let sources: [Source] }
    private struct Source: Identifiable { var id: String { url }; let name, url: String }

    var body: some View {
        List {
            ForEach(steps) { step in
                Section {
                    Label { Text(step.title).font(.headline) } icon: { Image(systemName: step.symbol).foregroundStyle(Color.brand) }
                    Text(step.text).font(.subheadline)
                    ForEach(step.sources) { source in
                        if let url = URL(string: source.url) { Link(destination: url) { Text(source.name).font(.caption) } }
                    }
                }
            }
            Section(language.text("How sure is this?", "Որքանո՞վ է սա հաստատված")) {
                Text(language.text("We found no trial of only skinny beginners. The food advice comes from lifters and healthy adults in general, and the calorie steps are a rule of thumb: your scale decides.",
                                   "Միայն նիհար սկսնակների մասնակցությամբ փորձարկում չգտանք։ Սննդի խորհուրդները գալիս են մարզվողների և առողջ մեծահասակների հետազոտություններից, իսկ կալորիաների քայլերը մոտավոր կանոն են․ որոշողը կշեռքդ է։"))
                    .font(.subheadline)
                Text(language.text("See a doctor if you lose weight without trying, or stay very light although you eat a lot.", "Դիմիր բժշկի, եթե նիհարում ես առանց ջանք գործադրելու կամ շատ ես ուտում, բայց քաշդ մնում է շատ ցածր։"))
                    .font(.subheadline)
            }
        }
        .navigationTitle(language.text("How to build up", "Ինչպես զանգված հավաքել")).navigationBarTitleDisplayMode(.inline)
    }

    private var steps: [Step] {
        let gain = WeightGain(data: data)
        let target = gain.map { language.text(" For you: \(language.number($0.target.lowerBound, digits: 2))–\(language.number($0.target.upperBound, digits: 2)) kg a week.",
                                              " Քեզ համար՝ շաբաթական \(language.number($0.target.lowerBound, digits: 2))–\(language.number($0.target.upperBound, digits: 2)) կգ։") } ?? ""
        let protein = gain.map { language.text(" For you: \($0.protein.lowerBound)–\($0.protein.upperBound) g.", " Քեզ համար՝ \($0.protein.lowerBound)–\($0.protein.upperBound) գ։") } ?? ""
        return [
            Step(id: 1, symbol: "fork.knife", title: language.text("Eat a little more than you burn", "Կեր ծախսածիցդ մի փոքր ավելի"),
                 text: language.text("About 10–20% more, often 250–500 kcal a day. Aim to gain 0.25–0.5% of your weight a week. In trained lifters a larger surplus mostly added fat, not muscle.",
                                     "Մոտ 10–20%-ով ավելի, հաճախ՝ օրական 250–500 կկալ։ Նպատակը շաբաթական քաշիդ 0.25–0.5%-ն է։ Մարզված մարդկանց մոտ ավելի մեծ ավելցուկը հիմնականում ճարպ էր ավելացնում, ոչ թե մկան։") + target,
                 sources: [Source(name: "Iraki et al., 2019", url: "https://pubmed.ncbi.nlm.nih.gov/31247944/"), Source(name: "Helms et al., 2023", url: "https://pubmed.ncbi.nlm.nih.gov/37914977/")]),
            Step(id: 2, symbol: "fish.fill", title: language.text("Get enough protein", "Ստացիր բավարար սպիտակուց"),
                 text: language.text("1.6 g for each kg of body weight a day, up to 2.2 g to be safe. More brought no further muscle on average.",
                                     "Օրական 1.6 գ՝ մարմնի քաշի յուրաքանչյուր կգ-ի համար, ապահովության համար՝ մինչև 2.2 գ։ Դրանից ավելին միջինում լրացուցիչ մկան չի տվել։") + protein,
                 sources: [Source(name: "Morton et al., 2018", url: "https://pubmed.ncbi.nlm.nih.gov/28698222/"), Source(name: "Nunes et al., 2022", url: "https://pubmed.ncbi.nlm.nih.gov/35187864/")]),
            Step(id: 3, symbol: "dumbbell.fill", title: language.text("Train each muscle about twice a week", "Մարզիր յուրաքանչյուր մկան շաբաթը մոտ երկու անգամ"),
                 text: language.text("Build workouts on multi-joint lifts and work towards 10 hard sets a week for each muscle. Whole-body and split weeks work equally well with the same sets, so choose the one you will keep to.",
                                     "Մարզումների հիմքը թող լինեն բազային վարժությունները, և աստիճանաբար հասիր յուրաքանչյուր մկանի համար շաբաթական 10 ծանր մոտեցման։ Նույն քանակի դեպքում ամբողջ մարմնի և բաժանված մարզումները հավասար արդյունք են տալիս․ ընտրիր այն, որին կհետևես։"),
                 sources: [Source(name: "Ramos-Campo et al., 2024", url: "https://pubmed.ncbi.nlm.nih.gov/38595233/")]),
            Step(id: 4, symbol: "chart.line.uptrend.xyaxis", title: language.text("Add weight or reps over time", "Ժամանակի ընթացքում ավելացրու քաշը կամ կրկնությունները"),
                 text: language.text("End sets with 1–3 reps left and log your RIR. The app raises the weight when you are ready.",
                                     "Մոտեցումն ավարտիր, երբ մնացել է 1–3 կրկնություն, և գրանցիր RIR-ը։ Հավելվածը կբարձրացնի քաշը, երբ պատրաստ լինես։"),
                 sources: [Source(name: "Robinson et al., 2024", url: "https://doi.org/10.1007/s40279-024-02069-2")]),
            Step(id: 5, symbol: "bed.double.fill", title: language.text("Sleep 7 hours or more", "Քնիր 7 ժամ կամ ավելի"),
                 text: language.text("One night without sleep cut muscle building by 18% in a small study, and several short nights in a row lowered strength in big lifts.",
                                     "Փոքր հետազոտության մեջ մեկ անքուն գիշերը 18%-ով նվազեցրել է մկանների կառուցումը, իսկ մի քանի կարճ գիշեր անընդմեջ՝ թուլացրել ուժը բազային վարժություններում։"),
                 sources: [Source(name: "Lamon et al., 2021", url: "https://pubmed.ncbi.nlm.nih.gov/33400856/"), Source(name: "Knowles et al., 2018", url: "https://pubmed.ncbi.nlm.nih.gov/29422383/")]),
            Step(id: 6, symbol: "figure.run", title: language.text("Cardio is fine", "Կարդիոն չի խանգարում"),
                 text: language.text("It did not reduce muscle size gains overall. It burns energy, so eat that back.", "Ընդհանուր առմամբ այն չի նվազեցրել մկանների աճը։ Բայց էներգիա է ծախսում, ուստի լրացրու այն սնունդով։"),
                 sources: [Source(name: "Schumann et al., 2022", url: "https://pubmed.ncbi.nlm.nih.gov/34757594/")]),
            Step(id: 7, symbol: "calendar", title: language.text("Plan your days", "Պլանավորիր օրերդ"),
                 text: language.text("Deciding when you will train helps a little, if you keep coming back to the plan. The calendar button on Today plans your week.", "Նախապես որոշելը, թե երբ ես մարզվելու, փոքր-ինչ օգնում է, եթե պարբերաբար վերադառնում ես պլանին։ «Այսօր» էջի օրացույցի կոճակով կարող ես պլանավորել շաբաթդ։"),
                 sources: [Source(name: "Silva et al., 2018", url: "https://pmc.ncbi.nlm.nih.gov/articles/PMC6235272/")]),
            Step(id: 8, symbol: "pills.fill", title: language.text("Creatine is optional", "Կրեատինը պարտադիր չէ"),
                 text: language.text("With training it added about 1 kg of lean mass on average, part of which may be water. Ask a doctor first if you have kidney problems.",
                                     "Մարզումների հետ այն միջինում ավելացրել է մոտ 1 կգ ոչ ճարպային զանգված, որի մի մասը կարող է ջուր լինել։ Երիկամների խնդրի դեպքում նախ դիմիր բժշկի։"),
                 sources: [Source(name: "Delpino et al., 2022", url: "https://pubmed.ncbi.nlm.nih.gov/35986981/")])
        ]
    }
}
