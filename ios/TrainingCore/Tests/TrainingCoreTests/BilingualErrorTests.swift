import Testing
@testable import TrainingCore

struct BilingualErrorTests {
    @Test(arguments: [WorkoutError.finished, .missingExercise, .missingSet, .invalidWeight, .invalidAmount, .invalidRIR, .emptyWorkout,
                      .activeWorkoutExists, .duplicateRecord, .loggedExercise, .invalidGrouping, .invalidDrop, .notFinished, .futureDate])
    func workoutErrorsAreTranslated(_ error: WorkoutError) {
        #expect(error.message(.hy) != error.message(.en))
        #expect(error.localizedDescription == error.message(.en))
    }

    @Test func enteredValuesAreNamedInArmenian() throws {
        #expect(throws: DataError.self) { try MetricService().record(kind: .weights, date: "2026-12-23", values: ["kg": "-1"]) }
        #expect(DataError.invalid("Weight · kg").message(.hy).contains("Քաշ · կգ"))
        #expect(DataError.invalid("sleep (0–24 hours)").message(.hy).contains("քունը"))
        #expect(DataError.invalid("sessions/42").message(.hy).contains("sessions/42"))
    }

    @Test func mainMusclesAreTheFullyTrainedOnes() throws {
        let filterOrder = ["chest", "triceps", "shoulders"]
        #expect(ExerciseProfile.primaryMuscles(roles: ["shoulders": 0.5, "triceps": 1, "chest": 1], order: filterOrder) == ["chest", "triceps"])
    }
}
