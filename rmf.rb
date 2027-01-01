class Rmf < Formula
  desc "Rich Molecular Format library"
  homepage "https://integrativemodeling.org/rmf/"
  url "https://github.com/salilab/rmf/archive/refs/tags/1.8.0.tar.gz"
  sha256 "1d4359529b460b0d0deedab38c8b439444e9a724eb8ba3fad55f8338cd903f99"
  license "Apache-2.0"
  revision 1

  bottle do
    root_url "https://salilab.org/homebrew/bottles"
    sha256 arm64_tahoe:       "3ed7d1c80d14e87fa94bebed0d77cc2e3eb5273eb14b210131201443628d9d13"
    sha256 arm64_sequoia:     "4e3d5551a076c7ec2d97450d93823fe54751d0cd5610bf19f3e3b441bde4bbab"
    sha256 arm64_golden_gate: "e111f10d06ddfc82681066f704833bfe71e0ca134090e9e7ad82e16b892082ac"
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
