package com.dejitarunoseireinoapuri.saikorodojo.feature.game.domain

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class GenerateLevelUseCaseTest {
    private val useCase = GenerateLevelUseCase()

    @Test
    fun `level one uses five six-sided dice`() {
        val level = useCase.execute(levelNumber = 1, seedBase = 10L)

        assertEquals(5, level.diceCount)
        assertTrue(level.diceTypes.all { it == DiceType.D6 })
    }

    @Test
    fun `first stage ends at ten and second stage spans levels eleven to thirty`() {
        assertEquals(1, stageForLevel(10))
        assertEquals(2, stageForLevel(11))
        assertEquals(2, stageForLevel(30))
        assertEquals(3, stageForLevel(31))
        assertEquals(3, stageForLevel(55))
        assertEquals(4, stageForLevel(56))
    }

    @Test
    fun `dice count scales by updated stage thresholds`() {
        val stageTwo = useCase.execute(levelNumber = 11, seedBase = 10L)
        val stageThree = useCase.execute(levelNumber = 31, seedBase = 10L)
        val stageFive = useCase.execute(levelNumber = 81, seedBase = 10L)

        assertEquals(8, stageTwo.diceCount)
        assertEquals(11, stageThree.diceCount)
        assertEquals(17, stageFive.diceCount)
    }
}
