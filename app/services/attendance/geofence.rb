module Attendance
  class Geofence
    EARTH_RADIUS_M = 6_371_000

    # Returns { within: true/false, distance_m: float, enabled: bool, reason: string }
    def self.check(tenant:, lat:, lng:)
      return { enabled: false, within: true, distance_m: nil, reason: nil } unless tenant.enforce_geofence?
      return { enabled: true, within: false, distance_m: nil, reason: "Location required" } if lat.blank? || lng.blank?
      return { enabled: true, within: true, distance_m: nil, reason: "No work-site coordinates configured" } if tenant.work_lat.blank? || tenant.work_lng.blank?

      distance = haversine_m(tenant.work_lat, tenant.work_lng, lat, lng)
      radius = tenant.work_radius_m.to_i
      within = distance <= radius

      {
        enabled: true,
        within: within,
        distance_m: distance.round(0),
        reason: within ? nil : "Outside work-site radius (#{distance.round(0)}m > #{radius}m)"
      }
    end

    def self.haversine_m(lat1, lng1, lat2, lng2)
      r = EARTH_RADIUS_M
      phi1 = lat1.to_f * Math::PI / 180.0
      phi2 = lat2.to_f * Math::PI / 180.0
      delta_phi = (lat2.to_f - lat1.to_f) * Math::PI / 180.0
      delta_lambda = (lng2.to_f - lng1.to_f) * Math::PI / 180.0

      a = Math.sin(delta_phi / 2)**2 + Math.cos(phi1) * Math.cos(phi2) * Math.sin(delta_lambda / 2)**2
      c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
      r * c
    end
  end
end
