package demo.pudge.showcase

import org.junit.Assert.*
import org.junit.Test

class CareTest {
    @Test fun manualChoiceSurvivesNewEvidence() {
        val state = Care().adjust(-15).laterSignal()
        assertEquals("22:45", clock(state.shown))
        assertEquals("23:20", clock(state.useEstimate().shown))
        assertEquals("22:30", clock(state.bedtime))
    }
    @Test fun sampleIsBounded() {
        assertEquals("22:30", clock(Care().adjust(-120).shown))
        assertEquals("23:45", clock(Care().adjust(90).shown))
    }
    @Test fun togglingTwiceRestoresMeal() {
        assertEquals(Care(), Care().toggle("Lunch").toggle("Lunch"))
    }
}
