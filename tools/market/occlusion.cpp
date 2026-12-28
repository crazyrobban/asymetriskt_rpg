// Offline only. Cast cosine-weighted rays over the upper hemisphere of each
// vertex so that the hems, fittings and stacked goods still read in shade.
#include <embree4/rtcore.h>
#include <array>
#include <cmath>
#include <iostream>
#include <vector>

struct Point {
    float x, y, z;
    Point operator+(Point b) const { return {x+b.x, y+b.y, z+b.z}; }
    Point operator*(float f) const { return {x*f, y*f, z*f}; }
    Point cross(Point b) const { return {y*b.z-z*b.y, z*b.x-x*b.z, x*b.y-y*b.x}; }
    Point unit() const { return *this * (1.f/std::sqrt(x*x+y*y+z*z+1e-16f)); }
};

int main() {
    unsigned vertices, faces;
    std::cin.read(reinterpret_cast<char*>(&vertices), 4);
    std::cin.read(reinterpret_cast<char*>(&faces), 4);
    if (!std::cin || !vertices || !faces) return 1;
    auto device = rtcNewDevice(nullptr);
    if (!device) return 1;
    auto scene = rtcNewScene(device);
    auto mesh = rtcNewGeometry(device, RTC_GEOMETRY_TYPE_TRIANGLE);
    auto *p = static_cast<Point*>(rtcSetNewGeometryBuffer(mesh, RTC_BUFFER_TYPE_VERTEX,
            0, RTC_FORMAT_FLOAT3, sizeof(Point), vertices));
    void *index = rtcSetNewGeometryBuffer(mesh, RTC_BUFFER_TYPE_INDEX, 0,
            RTC_FORMAT_UINT3, 12, faces);
    std::vector<Point> normals(vertices);
    std::cin.read(reinterpret_cast<char*>(p), 12*vertices);
    std::cin.read(reinterpret_cast<char*>(normals.data()), 12*vertices);
    std::cin.read(reinterpret_cast<char*>(index), 12*faces);
    if (!std::cin) return 1;
    rtcCommitGeometry(mesh);
    rtcAttachGeometry(scene, mesh);
    rtcCommitScene(scene);
    std::array<Point, 72> samples;
    for (unsigned j = 0; j < samples.size(); ++j) {
        float t = (j+.5f)/samples.size();
        float angle = j*2.39996323f;
        samples[j] = {std::sqrt(t)*std::sin(angle), std::sqrt(t)*std::cos(angle), std::sqrt(1-t)};
    }
    std::vector<float> shade(vertices);
    #pragma omp parallel for schedule(dynamic, 256)
    for (unsigned i = 0; i < vertices; ++i) {
        Point n = normals[i];
        Point tangent = n.cross(std::abs(n.y) < .85f ? Point{0,1,0} : Point{0,0,1}).unit();
        Point side = n.cross(tangent);
        Point o = p[i]+n*.36f;
        float hit = 0;
        for (auto s: samples) {
            Point dir = tangent*s.x + side*s.y + n*s.z;
            RTCRayHit r{};
            r.ray = {o.x, o.y, o.z, .16f, dir.x, dir.y, dir.z, 0, 360, ~0u, 0, 0};
            r.hit.geomID = RTC_INVALID_GEOMETRY_ID;
            rtcIntersect1(scene, &r);
            if (r.hit.geomID != RTC_INVALID_GEOMETRY_ID)
                hit += (1-r.ray.tfar/360.f)/(1+r.ray.tfar/92.f);
        }
        shade[i] = 1.f-hit/samples.size();
    }
    std::cout.write(reinterpret_cast<char*>(shade.data()), 4*vertices);
    rtcReleaseGeometry(mesh);
    rtcReleaseScene(scene);
    rtcReleaseDevice(device);
    return 0;
}
