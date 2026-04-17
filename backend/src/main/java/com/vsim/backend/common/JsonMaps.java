package com.vsim.backend.common;

import java.util.LinkedHashMap;
import java.util.Map;

public final class JsonMaps {

    private JsonMaps() {
    }

    public static Map<String, Object> of(Object... keyValues) {
        LinkedHashMap<String, Object> map = new LinkedHashMap<>();
        for (int index = 0; index < keyValues.length; index += 2) {
            map.put(String.valueOf(keyValues[index]), keyValues[index + 1]);
        }
        return map;
    }
}
