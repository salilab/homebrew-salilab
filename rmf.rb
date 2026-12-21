class Rmf < Formula
  desc "Rich Molecular Format library"
  homepage "https://integrativemodeling.org/rmf/"
  url "https://github.com/salilab/rmf/archive/refs/tags/1.8.0.tar.gz"
  sha256 "1d4359529b460b0d0deedab38c8b439444e9a724eb8ba3fad55f8338cd903f99"
  license "Apache-2.0"

  bottle do
    root_url "https://salilab.org/homebrew/bottles"
    sha256 arm64_tahoe:       "30cb2061a1c806694d619649baab256aa448c91bb66088b9d7c7284f80a8e468"
    sha256 arm64_sequoia:     "ad984eed3e4ba670065064bf5206d3fa904f8bbb94d0a1bf6d7c021f4bd77b2d"
    sha256 arm64_golden_gate: "6b544ed4e163233536628f1c8d10217493cdfa7f52070f306c3ea638fedbcf31"
  end

  depends_on "cmake" => :build
  depends_on "pkg-config" => :build
  depends_on "swig" => :build

  depends_on "boost"
  depends_on "hdf5"
  depends_on "numpy"
  depends_on "python@3.15"

  def install
    ENV.cxx11
    pybin = formula_opt_bin("python@3.15")/"python3.15"
    pyver = Language::Python.major_minor_version pybin
    args = std_cmake_args
    args << ".."
    args << "-DCMAKE_INSTALL_PYTHONDIR=#{lib}/python#{pyver}/site-packages"
    # Don't install in lib64 on Linux systems
    args << "-DCMAKE_INSTALL_LIBDIR=#{lib}"
    # Don't link against log4cxx, even if available, since then the
    # bottle won't work on systems without log4cxx installed
    args << "-DLog4CXX_LIBRARY=Log4CXX_LIBRARY-NOTFOUND"
    args << "-DPython3_EXECUTABLE:FILEPATH=#{pybin}"
    # Work around boost/clang incompatibility
    args << "-DCMAKE_CXX_FLAGS=-D_LIBCPP_ENABLE_CXX17_REMOVED_UNARY_BINARY_FUNCTION"

    mkdir "build" do
      system "cmake", *args
      system "make"
      system "make", "install"
    end
  end

  test do
    pythons = [formula_opt_bin("python@3.15")/"python3.15"]
    pythons.each do |python|
      system python, "-c", "import RMF; assert(RMF.__version__ == '1.8.0')"
      system python, "-c", "import RMF; assert(hasattr(RMF, 'get_all_global_coordinates'))"
    end
    system "#{bin}/rmf3_dump", "--version"
  end
end
