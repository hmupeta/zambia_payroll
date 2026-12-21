require "test_helper"

class Attendance::GeofenceTest < ActiveSupport::TestCase
  def tenant_with(enforce:, lat: nil, lng: nil, radius: 200)
    t = Tenant.new(enforce_geofence: enforce, work_lat: lat, work_lng: lng, work_radius_m: radius)
    # Don't save — just use the in-memory record for check() which reads attributes
    t
  end

  test "disabled geofence returns within:true" do
    t = tenant_with(enforce: false)
    res = Attendance::Geofence.check(tenant: t, lat: nil, lng: nil)

    refute res[:enabled]
    assert res[:within]
  end

  test "enabled geofence rejects missing coordinates" do
    t = tenant_with(enforce: true, lat: -15.4067, lng: 28.2871)
    res = Attendance::Geofence.check(tenant: t, lat: nil, lng: nil)

    assert res[:enabled]
    refute res[:within]
    assert_match(/Location required/, res[:reason])
  end

  test "enabled geofence rejects out-of-range location" do
    t = tenant_with(enforce: true, lat: -15.4067, lng: 28.2871, radius: 200)
    # ~5km away
    res = Attendance::Geofence.check(tenant: t, lat: -15.4500, lng: 28.2871)

    assert res[:enabled]
    refute res[:within]
    assert_match(/Outside work-site radius/, res[:reason])
  end

  test "enabled geofence accepts location within radius" do
    t = tenant_with(enforce: true, lat: -15.4067, lng: 28.2871, radius: 500)
    # ~50m away
    res = Attendance::Geofence.check(tenant: t, lat: -15.4067 + 0.0005, lng: 28.2871)

    assert res[:enabled]
    assert res[:within]
    assert_nil res[:reason]
  end

  test "haversine 1 degree latitude ≈ 111km" do
    d = Attendance::Geofence.haversine_m(0, 0, 1, 0)
    assert_in_delta 111_195, d, 500
  end
end
