package com.vsim.backend.common;

import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;

public final class ShanghaiTime {

    private static final ZoneOffset OFFSET = ZoneOffset.ofHours(8);
    private static final DateTimeFormatter ISO_FORMATTER = DateTimeFormatter.ISO_OFFSET_DATE_TIME;

    private ShanghaiTime() {
    }

    public static LocalDateTime parse(String isoValue) {
        return OffsetDateTime.parse(isoValue).toLocalDateTime();
    }

    public static String format(LocalDateTime dateTime) {
        if (dateTime == null) {
            return null;
        }
        return dateTime.atOffset(OFFSET).format(ISO_FORMATTER);
    }

    public static LocalDateTime nowLocal() {
        return LocalDateTime.now(OFFSET);
    }
}
